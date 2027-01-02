import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const ALLOWED_PLATFORMS = new Set([
  "android",
  "ios",
  "macos",
  "windows",
  "linux",
]);

const ALLOWED_POST_KEYS = new Set([
  "install_id",
  "platform",
  "os_version",
  "device_model",
  "app_version",
]);

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const APP_VERSION_REGEX = /^\d+\.\d+\.\d+\+\d+$/;
const COUNTRY_REGEX = /^[A-Z]{2}$/;
const MAX_BODY_BYTES = 2048;

// Ephemeral per-isolate salt so raw IPs are NEVER stored even in memory.
const EPHEMERAL_SALT = crypto.randomUUID();
const RATE_WINDOW_MS = 10 * 60 * 1000;
const MAX_REQ_PER_IP = 60;
const MAX_REQ_PER_INSTALL = 12;
const rateBuckets = new Map<string, { count: number; resetAt: number }>();

function checkRateLimit(key: string, limit: number): boolean {
  const now = Date.now();
  const entry = rateBuckets.get(key);
  if (!entry || now >= entry.resetAt) {
    rateBuckets.set(key, { count: 1, resetAt: now + RATE_WINDOW_MS });
    return true;
  }
  if (entry.count >= limit) return false;
  entry.count += 1;
  return true;
}

async function hashEphemeralIp(req: Request): Promise<string> {
  const rawIp =
    req.headers.get("cf-connecting-ip") ??
    req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ??
    "unknown";
  const data = new TextEncoder().encode(`${EPHEMERAL_SALT}:${rawIp}`);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .slice(0, 12)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function sanitizeText(raw: unknown, maxLen: number): string | null {
  if (typeof raw !== "string") return null;
  const cleaned = raw.replace(/[\r\n\t\x00-\x1F\x7F]/g, " ").trim();
  if (!cleaned) return null;
  return cleaned.slice(0, maxLen);
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, DELETE, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization, apikey",
    },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, DELETE, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization, apikey",
      },
    });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "Server configuration missing" }, 500);
  }

  const contentLen = Number(req.headers.get("content-length") ?? "0");
  if (Number.isFinite(contentLen) && contentLen > MAX_BODY_BYTES) {
    return jsonResponse({ error: "Payload too large" }, 413);
  }

  const ipHash = await hashEphemeralIp(req);
  if (!checkRateLimit(`ip:${ipHash}`, MAX_REQ_PER_IP)) {
    return jsonResponse({ error: "Rate limit exceeded" }, 429);
  }

  let body: Record<string, unknown>;
  try {
    const rawText = await req.text();
    if (new TextEncoder().encode(rawText).length > MAX_BODY_BYTES) {
      return jsonResponse({ error: "Payload too large" }, 413);
    }
    const parsed = JSON.parse(rawText);
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      return jsonResponse({ error: "Invalid JSON object" }, 400);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const installId =
    typeof body.install_id === "string"
      ? body.install_id.trim().toLowerCase()
      : "";
  if (!UUID_REGEX.test(installId)) {
    return jsonResponse({ error: "Invalid install_id" }, 400);
  }

  if (!checkRateLimit(`id:${installId}`, MAX_REQ_PER_INSTALL)) {
    return jsonResponse({ error: "Rate limit exceeded" }, 429);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);

  // Opt-out deletion (accepts DELETE or POST with { action: "opt_out", install_id })
  if (req.method === "DELETE" || body.action === "opt_out") {
    const { error } = await supabase
      .from("telemetry_active_devices")
      .delete()
      .eq("install_id", installId);
    if (error) {
      await supabase
        .from("telemetry_ingestion_errors")
        .insert({ error_code: "opt_out_failed" });
      return jsonResponse({ error: "Failed to delete telemetry row" }, 500);
    }
    return jsonResponse({ ok: true, opted_out: true });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  // Strictly reject unexpected fields so personal data can never be accepted.
  for (const key of Object.keys(body)) {
    if (!ALLOWED_POST_KEYS.has(key)) {
      return jsonResponse({ error: `Unexpected field: ${key}` }, 400);
    }
  }

  const platform =
    typeof body.platform === "string" ? body.platform.trim().toLowerCase() : "";
  if (!ALLOWED_PLATFORMS.has(platform)) {
    return jsonResponse({ error: "Invalid platform" }, 400);
  }

  const osVersion = sanitizeText(body.os_version, 48);
  const deviceModel = sanitizeText(body.device_model, 64);
  const appVersion = sanitizeText(body.app_version, 32);
  if (
    !osVersion ||
    !deviceModel ||
    !appVersion ||
    !APP_VERSION_REGEX.test(appVersion)
  ) {
    return jsonResponse(
      {
        error:
          "Valid os_version, device_model, and app_version (X.Y.Z+N) are required",
      },
      400,
    );
  }

  // Derive coarse country/region strictly from edge headers.
  // NEVER log, store, or return any client IP address.
  const rawCountry = (
    req.headers.get("cf-ipcountry") ??
    req.headers.get("x-vercel-ip-country") ??
    ""
  )
    .trim()
    .toUpperCase();
  const countryCode = COUNTRY_REGEX.test(rawCountry) ? rawCountry : null;
  const region = sanitizeText(
    req.headers.get("x-vercel-ip-country-region") ??
      req.headers.get("cf-region") ??
      null,
    64,
  );

  const nowIso = new Date().toISOString();
  const statDate = nowIso.slice(0, 10);

  const { error: upsertError } = await supabase
    .from("telemetry_active_devices")
    .upsert(
      {
        install_id: installId,
        platform,
        os_version: osVersion,
        device_model: deviceModel,
        app_version: appVersion,
        country_code: countryCode,
        region,
        last_seen_at: nowIso,
      },
      { onConflict: "install_id" },
    );

  if (upsertError) {
    await supabase
      .from("telemetry_ingestion_errors")
      .insert({ error_code: "active_device_upsert_failed" });
    return jsonResponse({ error: "Failed to record heartbeat" }, 500);
  }

  // Update daily aggregated counter (best-effort; never stores granular logs)
  const statCountry = countryCode ?? "ZZ";
  const { data: existingDaily } = await supabase
    .from("telemetry_daily_stats")
    .select("active_devices")
    .eq("stat_date", statDate)
    .eq("platform", platform)
    .eq("country_code", statCountry)
    .eq("app_version", appVersion)
    .maybeSingle();

  const { count: todayCount } = await supabase
    .from("telemetry_active_devices")
    .select("install_id", { count: "exact", head: true })
    .eq("platform", platform)
    .eq("app_version", appVersion)
    .gte("last_seen_at", `${statDate}T00:00:00Z`);

  const { error: dailyError } = await supabase.from("telemetry_daily_stats").upsert(
    {
      stat_date: statDate,
      platform,
      country_code: statCountry,
      app_version: appVersion,
      active_devices: todayCount ?? ((existingDaily?.active_devices ?? 0) + 1),
    },
    { onConflict: "stat_date,platform,country_code,app_version" },
  );
  if (dailyError) {
    console.error("telemetry_daily_stats upsert failed:", dailyError.message);
    await supabase
      .from("telemetry_ingestion_errors")
      .insert({ error_code: "daily_stats_upsert_failed" });
  }

  // Return minimal ack with zero IP or personal metadata echoed back
  return jsonResponse({ ok: true });
});
