import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const GITHUB_REPO = "abhaykumarbauddha-prog/Consistently.app";

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, OPTIONS",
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
        "Access-Control-Allow-Methods": "GET, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization, apikey",
      },
    });
  }

  if (req.method !== "GET") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const authHeader = req.headers.get("Authorization") ?? "";
  if (!supabaseUrl || !anonKey || !authHeader.startsWith("Bearer ")) {
    return jsonResponse({ error: "Unauthorized" }, 401);
  }

  // Verify caller is in public.admin_users via their own JWT + RLS
  const callerClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: isAdmin, error: adminErr } = await callerClient.rpc("is_admin");
  if (adminErr || !isAdmin) {
    return jsonResponse({ error: "Forbidden" }, 403);
  }

  const ghToken = Deno.env.get("GITHUB_TOKEN") ?? "";
  const ghHeaders: Record<string, string> = {
    Accept: "application/vnd.github+json",
    "User-Agent": "consistently-admin-stats",
  };
  if (ghToken) {
    ghHeaders.Authorization = `Bearer ${ghToken}`;
  }

  try {
    const res = await fetch(
      `https://api.github.com/repos/${GITHUB_REPO}/releases?per_page=20`,
      { headers: ghHeaders },
    );
    if (!res.ok) {
      return jsonResponse(
        { error: `GitHub API returned ${res.status}` },
        502,
      );
    }

    const releases = (await res.json()) as Array<{
      tag_name?: string;
      published_at?: string;
      assets?: Array<{ name?: string; download_count?: number }>;
    }>;

    let totalDownloads = 0;
    const assets: Array<{
      tag: string;
      name: string;
      download_count: number;
    }> = [];

    for (const rel of releases) {
      const tag = rel.tag_name ?? "";
      for (const asset of rel.assets ?? []) {
        const count = Number(asset.download_count ?? 0);
        totalDownloads += count;
        if (asset.name && !asset.name.endsWith("SHA256SUMS.txt")) {
          assets.push({ tag, name: asset.name, download_count: count });
        }
      }
    }

    return jsonResponse({
      total_downloads: totalDownloads,
      release_count: releases.length,
      assets,
      fetched_at: new Date().toISOString(),
    });
  } catch (err) {
    return jsonResponse({ error: `Fetch failed: ${err}` }, 502);
  }
});
