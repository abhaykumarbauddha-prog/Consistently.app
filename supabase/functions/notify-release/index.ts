import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const BATCH_SIZE = 20;
const BATCH_DELAY_MS = 1000;

interface NotifyPayload {
  version: string;
  release_notes?: string[];
  download_url?: string;
  template_url?: string;
  dry_run?: boolean;
}

interface SubscriberRow {
  id: string;
  email: string;
  last_notified_version: string | null;
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

function constantTimeEquals(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

async function signUnsubscribeToken(
  email: string,
  secret: string,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(email.toLowerCase().trim()),
  );
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const adminSecret = Deno.env.get("RELEASE_ADMIN_SECRET") ?? "";
  const providedSecret =
    req.headers.get("x-admin-secret") ??
    (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!adminSecret || !constantTimeEquals(providedSecret, adminSecret)) {
    return jsonResponse({ error: "Unauthorized" }, 401);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const resendApiKey = Deno.env.get("RESEND_API_KEY") ?? "";
  const fromEmail =
    Deno.env.get("FROM_EMAIL") ??
    "Abhay from Consistently <hello@consistently.app>";
  const unsubscribeSecret = Deno.env.get("UNSUBSCRIBE_SECRET") ?? "";
  const functionsBaseUrl = `${supabaseUrl}/functions/v1`;

  if (!supabaseUrl || !serviceRoleKey || !unsubscribeSecret) {
    return jsonResponse({ error: "Missing required server env vars" }, 500);
  }

  let payload: NotifyPayload;
  try {
    payload = (await req.json()) as NotifyPayload;
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const version = (payload.version ?? "").trim();
  if (!version) {
    return jsonResponse({ error: "version is required" }, 400);
  }

  const dryRun = payload.dry_run !== false;
  const downloadUrl =
    payload.download_url ?? "https://consistentlyapp.vercel.app/#download";
  const templateUrl =
    payload.template_url ?? "https://consistentlyapp.vercel.app/#template";
  const releaseNotes = Array.isArray(payload.release_notes)
    ? payload.release_notes
    : [];

  if (!dryRun && !resendApiKey) {
    return jsonResponse({ error: "RESEND_API_KEY is required" }, 500);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const { data: subscribers, error } = await supabase
    .from("waitlist")
    .select("id, email, last_notified_version")
    .is("unsubscribed_at", null);

  if (error) {
    return jsonResponse({ error: error.message }, 500);
  }

  const pending = ((subscribers ?? []) as SubscriberRow[]).filter(
    (row) => row.last_notified_version !== version,
  );

  if (dryRun) {
    return jsonResponse({
      dry_run: true,
      version,
      pending_count: pending.length,
      sample_recipients: pending.slice(0, 5).map((r) => r.email),
    });
  }

  const subject = `Consistently v${version} is live — download it free (offline-first)`;
  const notesHtml = releaseNotes.length
    ? `<ul>${releaseNotes.map((n) => `<li>${escapeHtml(n)}</li>`).join("")}</ul>`
    : "";
  const notesText = releaseNotes.length
    ? releaseNotes.map((n) => `- ${n}`).join("\n") + "\n\n"
    : "";

  let sentCount = 0;
  let failedCount = 0;
  const failures: Array<{ email: string; error: string }> = [];

  for (let i = 0; i < pending.length; i += BATCH_SIZE) {
    const batch = pending.slice(i, i + BATCH_SIZE);

    await Promise.all(
      batch.map(async (subscriber) => {
        const token = await signUnsubscribeToken(
          subscriber.email,
          unsubscribeSecret,
        );
        const unsubUrl = `${functionsBaseUrl}/unsubscribe?email=${encodeURIComponent(
          subscriber.email,
        )}&token=${encodeURIComponent(token)}`;

        const html = `<!doctype html>
<html>
  <body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; line-height: 1.6; color: #111827; max-width: 560px; margin: 0 auto; padding: 24px;">
    <h2 style="margin: 0 0 12px;">Consistently v${escapeHtml(version)} is live</h2>
    <p>Thanks for following the build. You can now download <strong>Consistently</strong> for free — offline-first, no account required.</p>
    ${notesHtml}
    <p style="margin: 24px 0;">
      <a href="${escapeHtml(downloadUrl)}" style="display: inline-block; background: #10b981; color: #052016; text-decoration: none; font-weight: 600; padding: 12px 20px; border-radius: 10px;">Download for Android, macOS, Windows &amp; Linux</a>
    </p>
    <p>Free 30-day starter template: <a href="${escapeHtml(templateUrl)}">${escapeHtml(templateUrl)}</a></p>
    <hr style="border: 0; border-top: 1px solid #e5e7eb; margin: 28px 0;" />
    <p style="font-size: 12px; color: #6b7280;">
      You received this email because you subscribed at consistently.app.<br />
      <a href="${escapeHtml(unsubUrl)}">Unsubscribe in one click</a>
    </p>
  </body>
</html>`;

        const text = `Consistently v${version} is live!\n\nDownload free (Android, macOS, Windows, Linux — offline-first, no account required):\n${downloadUrl}\n\n${notesText}Free 30-day starter template:\n${templateUrl}\n\nUnsubscribe: ${unsubUrl}\n`;

        const resendResp = await fetch("https://api.resend.com/emails", {
          method: "POST",
          headers: {
            Authorization: `Bearer ${resendApiKey}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            from: fromEmail,
            to: [subscriber.email],
            subject,
            html,
            text,
            headers: {
              "List-Unsubscribe": `<${unsubUrl}>`,
            },
          }),
        });

        if (!resendResp.ok) {
          failedCount++;
          const errText = await resendResp.text();
          failures.push({ email: subscriber.email, error: errText });
          return;
        }

        const updatePayload: Record<string, string> = {
          last_notified_version: version,
        };
        if (version.startsWith("1.0")) {
          updatePayload.notified_v1_at = new Date().toISOString();
        }

        const { error: updateError } = await supabase
          .from("waitlist")
          .update(updatePayload)
          .eq("id", subscriber.id);

        if (updateError) {
          failedCount++;
          failures.push({ email: subscriber.email, error: updateError.message });
          return;
        }
        sentCount++;
      }),
    );

    if (i + BATCH_SIZE < pending.length) {
      await new Promise((resolve) => setTimeout(resolve, BATCH_DELAY_MS));
    }
  }

  return jsonResponse({
    dry_run: false,
    version,
    sent_count: sentCount,
    failed_count: failedCount,
    failures,
  });
});
