interface WebhookPayload {
  type?: string;
  record?: {
    email?: string;
    goal?: string;
  };
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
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

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { "Content-Type": "application/json" },
    });
  }

  const webhookSecret = Deno.env.get("WELCOME_WEBHOOK_SECRET") ?? "";
  if (webhookSecret) {
    const provided = req.headers.get("x-webhook-secret") ?? "";
    if (provided !== webhookSecret) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
      });
    }
  }

  const resendApiKey = Deno.env.get("RESEND_API_KEY") ?? "";
  const fromEmail =
    Deno.env.get("FROM_EMAIL") ??
    "Abhay from Consistently <hello@consistently.app>";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const unsubscribeSecret = Deno.env.get("UNSUBSCRIBE_SECRET") ?? "";

  if (!resendApiKey || !supabaseUrl || !unsubscribeSecret) {
    return new Response(JSON.stringify({ error: "Missing env vars" }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  let body: WebhookPayload;
  try {
    body = (await req.json()) as WebhookPayload;
  } catch {
    return new Response(JSON.stringify({ error: "Invalid JSON" }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }

  const email = (body.record?.email ?? "").toLowerCase().trim();
  if (!email) {
    return new Response(JSON.stringify({ skipped: true }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  }

  const token = await signUnsubscribeToken(email, unsubscribeSecret);
  const unsubUrl = `${supabaseUrl}/functions/v1/unsubscribe?email=${encodeURIComponent(
    email,
  )}&token=${encodeURIComponent(token)}`;
  const downloadUrl = "https://consistently.app/#download";
  const templateUrl = "https://consistently.app/#template";

  const html = `<!doctype html>
<html>
  <body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; line-height: 1.6; color: #111827; max-width: 560px; margin: 0 auto; padding: 24px;">
    <h2 style="margin: 0 0 12px;">Welcome to Consistently</h2>
    <p>Thanks for subscribing to release alerts! You can grab <strong>Consistently v1.0.0</strong> anytime (free, offline-first, no account required):</p>
    <p style="margin: 20px 0;">
      <a href="${escapeHtml(downloadUrl)}" style="display: inline-block; background: #10b981; color: #052016; text-decoration: none; font-weight: 600; padding: 12px 20px; border-radius: 10px;">Download Consistently v1.0.0</a>
    </p>
    <p>Grab your free 30-day starter template here: <a href="${escapeHtml(templateUrl)}">${escapeHtml(templateUrl)}</a></p>
    <hr style="border: 0; border-top: 1px solid #e5e7eb; margin: 28px 0;" />
    <p style="font-size: 12px; color: #6b7280;">
      <a href="${escapeHtml(unsubUrl)}">Unsubscribe in one click</a>
    </p>
  </body>
</html>`;

  const text = `Welcome to Consistently!\n\nDownload v1.0.0 free (offline-first, no account needed):\n${downloadUrl}\n\nFree 30-day starter template:\n${templateUrl}\n\nUnsubscribe: ${unsubUrl}\n`;

  const resp = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${resendApiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: fromEmail,
      to: [email],
      subject: "Welcome to Consistently — download v1.0.0 + free template",
      html,
      text,
      headers: {
        "List-Unsubscribe": `<${unsubUrl}>`,
      },
    }),
  });

  if (!resp.ok) {
    return new Response(JSON.stringify({ error: await resp.text() }), {
      status: 502,
      headers: { "Content-Type": "application/json" },
    });
  }

  return new Response(JSON.stringify({ ok: true }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
