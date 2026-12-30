import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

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

function htmlPage(title: string, message: string, status = 200): Response {
  const html = `<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${title} — Consistently</title>
  </head>
  <body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; background: #0a0c0f; color: #f3f5f8; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; padding: 24px;">
    <main style="max-width: 440px; background: #141820; border: 1px solid rgba(255,255,255,0.1); border-radius: 14px; padding: 28px; text-align: center;">
      <h1 style="font-size: 22px; margin: 0 0 10px;">${title}</h1>
      <p style="color: #9aa4b2; margin: 0 0 20px;">${message}</p>
      <a href="https://consistently.app" style="color: #34d399; text-decoration: none; font-weight: 600;">Back to consistently.app</a>
    </main>
  </body>
</html>`;
  return new Response(html, {
    status,
    headers: { "Content-Type": "text/html; charset=utf-8" },
  });
}

Deno.serve(async (req: Request) => {
  const url = new URL(req.url);
  const email = (url.searchParams.get("email") ?? "").toLowerCase().trim();
  const token = (url.searchParams.get("token") ?? "").toLowerCase().trim();

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const unsubscribeSecret = Deno.env.get("UNSUBSCRIBE_SECRET") ?? "";

  if (!email || !token || !supabaseUrl || !serviceRoleKey || !unsubscribeSecret) {
    return htmlPage(
      "Invalid link",
      "This unsubscribe link is incomplete or invalid.",
      400,
    );
  }

  const expected = await signUnsubscribeToken(email, unsubscribeSecret);
  if (!constantTimeEquals(token, expected)) {
    return htmlPage(
      "Invalid link",
      "We could not verify this unsubscribe token.",
      403,
    );
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const { error } = await supabase
    .from("waitlist")
    .update({ unsubscribed_at: new Date().toISOString() })
    .eq("email", email);

  if (error) {
    return htmlPage(
      "Something went wrong",
      "Please try again later or reply to any email from Consistently.",
      500,
    );
  }

  return htmlPage(
    "You're unsubscribed",
    "You will no longer receive release emails from Consistently. You can still download the app anytime without signing up.",
  );
});
