# Waitlist Backend & Free Deploy Guide

Your landing page works out of the box right now using `localStorage`. When you're ready to collect **real** signups and put `Consistently.app` live on the internet, follow these two steps (takes ~10 minutes total, ₹0 cost).

---

## Step 1 — Connect Supabase (Recommended)

Your site is already wired to talk directly to Supabase via REST API (no npm install or build step needed).

1. **Create a project** at `supabase.com` (free tier is plenty).
2. **Create the `waitlist` table + security rules:**
   - Open **SQL Editor → New query** in your Supabase Dashboard.
   - Paste everything from [supabase-schema.sql](supabase-schema.sql) and click **Run**.
   - This creates `public.waitlist` with a unique case-insensitive `email` index and enables **Row Level Security (RLS)** so visitors can *only* insert their own row (nobody can read other users' emails or WhatsApp numbers).
3. **Paste your API keys into [app.js](app.js):**
   - Go to **Project Settings → API** in Supabase.
   - Copy your **Project URL** and your **anon / publishable key**.
   - Fill in `SUPABASE_CONFIG` at the top of `app.js`:
     ```js
     const SUPABASE_CONFIG = {
       url: "https://YOUR_PROJECT_REF.supabase.co",
       anonKey: "YOUR_PUBLISHABLE_OR_ANON_KEY",
       table: "waitlist",
     };
     ```
4. **View your signups** anytime inside Supabase → **Table Editor → `waitlist`**.

> **Note:** Never put your `service_role` / secret key in `app.js` — only use the `anon` / publishable key. Because RLS is enabled with an `INSERT`-only policy, the public key is safe in frontend code.

---

### Alternative: Google Sheets (Free unlimited rows — 5 minutes)
1. Create a Google Sheet with headers: `createdAt | email | goal | whatsapp | source`.
2. Open **Extensions → Apps Script** and paste:
   ```js
   function doPost(e) {
     const sheet = SpreadsheetApp.getActiveSpreadsheet().getActiveSheet();
     const data = JSON.parse(e.postData.contents);
     sheet.appendRow([
       data.createdAt || new Date().toISOString(),
       data.email || "",
       data.goal || "",
       data.whatsapp || "",
       data.source || ""
     ]);
     return ContentService
       .createTextOutput(JSON.stringify({ ok: true }))
       .setMimeType(ContentService.MimeType.JSON);
   }
   ```
3. Click **Deploy → New deployment → Web app** (Execute as: *Me*, Who has access: *Anyone*).
4. Copy the Web App URL and paste it into `WAITLIST_ENDPOINT` in `app.js`.

> **Tip:** With Google Apps Script, note that `fetch` sends JSON with `Content-Type: application/json`, which can trigger a CORS preflight. If your browser blocks it, switch the request header in `app.js` to `"Content-Type": "text/plain;charset=utf-8"` — Apps Script still parses `e.postData.contents` identically!

---

## Step 2 — Deploy Live for Free

Because there is no build step, any static host works directly:

### Vercel (Recommended)
1. Push this folder to a GitHub repo named `consistently-app`.
2. Go to `vercel.com` → **Add New Project** → import the repo.
3. Leave Build Command and Output Directory blank → click **Deploy**.
4. Connect your custom domain (`consistently.app` or a free `.vercel.app` subdomain first).

### Netlify Drop (Zero Git needed)
1. Go to `app.netlify.com/drop`.
2. Drag and drop the `Consistently.app` folder.
3. You get a live HTTPS URL instantly.

---

## Step 3 — Update Your Social Links

In [index.html](index.html), replace the placeholder URLs inside `.social-links` with your actual YouTube, Instagram, and X handles.

Before your first Short goes live, test:
- [ ] Submit a real email in the form and confirm it arrives.
- [ ] Click **Download Free Template (.md)** and verify the file opens cleanly.
- [ ] Open the live URL on your phone to confirm mobile layout looks crisp.

---

## Step 4 — Launch Email & Release Alerts (Supabase Edge Functions + Resend)

Re-run [supabase-schema.sql](supabase-schema.sql) once so `platform`, `unsubscribed_at`, `notified_v1_at`, and `last_notified_version` columns exist (idempotent — safe on existing data).

### 1. Set secrets (never commit these!)
```sh
supabase secrets set \
  RESEND_API_KEY="re_xxxxxxxxxxxxxxxxx" \
  RELEASE_ADMIN_SECRET="$(openssl rand -hex 32)" \
  UNSUBSCRIBE_SECRET="$(openssl rand -hex 32)" \
  FROM_EMAIL="Abhay from Consistently <hello@consistently.app>"
```

### 2. Deploy Edge Functions
```sh
supabase functions deploy unsubscribe --no-verify-jwt
supabase functions deploy notify-release --no-verify-jwt
supabase functions deploy welcome-subscriber --no-verify-jwt
```
*(Security: `notify-release` requires `x-admin-secret` / `Authorization` matching `RELEASE_ADMIN_SECRET`; `unsubscribe` requires a valid HMAC-SHA256 token signed with `UNSUBSCRIBE_SECRET`.)*

### 3. Dry-run test first (sends zero emails)
```sh
curl -X POST "https://YOUR_PROJECT_REF.supabase.co/functions/v1/notify-release" \
  -H "Content-Type: application/json" \
  -H "x-admin-secret: YOUR_RELEASE_ADMIN_SECRET" \
  -d '{
    "version": "1.0.0",
    "release_notes": [
      "Minimal Mode with 5 optional module toggles",
      "Rolling 21-Day Momentum & 21-Day Lock-In grid",
      "Never Miss Twice rescue banner & 2-min focus handoff",
      "Weekly Pattern Autopsy & Identity Statement friction wall"
    ],
    "download_url": "https://consistentlyapp.vercel.app/#download",
    "template_url": "https://consistentlyapp.vercel.app/#template",
    "dry_run": true
  }'
```

### 4. Send the real v1.0.0 launch broadcast
Change `"dry_run": true` to `"dry_run": false` in the command above. Each subscriber receives the email at most once per version (`last_notified_version` updates only after Resend confirms delivery).

### 5. Optional: Automatic welcome emails
In Supabase Dashboard → **Database → Webhooks**, create an `INSERT` webhook on `public.waitlist` pointing to `https://YOUR_PROJECT_REF.supabase.co/functions/v1/welcome-subscriber` with header `x-webhook-secret` matching `WELCOME_WEBHOOK_SECRET`.

---

## Step 5 — Optional Privacy-First Telemetry & Live Admin Dashboard

Telemetry is **OFF by default** and makes **zero** network requests unless the user explicitly enables it in **Settings → Privacy & Telemetry** AND the build defines `TELEMETRY_ENDPOINT` + `SUPABASE_ANON_KEY`.

### 1. Apply the telemetry & admin SQL migration
In Supabase Dashboard → **SQL Editor → New query**, paste and run [supabase/migrations/20270102_telemetry_admin.sql](supabase/migrations/20270102_telemetry_admin.sql).

This idempotently creates:
- `public.admin_users`
- `public.telemetry_active_devices` (Realtime enabled)
- `public.telemetry_daily_stats`
- Strict RLS on all tables (including `public.waitlist` so `anon` and normal users have **zero** `SELECT` access)
- 5 `SECURITY DEFINER` RPCs guarded by `public.is_admin()`

### 2. Create your Admin user
1. In Supabase Dashboard → **Authentication → Users → Add user**, create your admin email + strong password.
2. Copy the new user's UUID and insert it into `public.admin_users`:
   ```sql
   INSERT INTO public.admin_users (user_id)
   VALUES ('YOUR_ADMIN_AUTH_USER_UUID')
   ON CONFLICT (user_id) DO NOTHING;
   ```

### 3. Deploy the `telemetry-heartbeat` Edge Function
```sh
supabase functions deploy telemetry-heartbeat --no-verify-jwt
```
*(No extra secrets are required beyond Supabase's built-in `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`. The function validates an exact field allowlist, reads country/region only from edge headers, and **never** logs or stores client IP addresses.)*

### 4. Wire `--dart-define` flags in local & release builds
Local run/build example:
```sh
flutter build apk --release \
  --dart-define=TELEMETRY_ENDPOINT="https://YOUR_PROJECT_REF.supabase.co/functions/v1/telemetry-heartbeat" \
  --dart-define=SUPABASE_ANON_KEY="YOUR_PUBLISHABLE_OR_ANON_KEY"
```
For GitHub Actions release builds in [.github/workflows/release.yml](.github/workflows/release.yml), add repository **Variables** (not `service_role`!) named `TELEMETRY_ENDPOINT` and `SUPABASE_ANON_KEY`, then pass:
```yaml
--dart-define=TELEMETRY_ENDPOINT=${{ vars.TELEMETRY_ENDPOINT }} \
--dart-define=SUPABASE_ANON_KEY=${{ vars.SUPABASE_ANON_KEY }}
```
*(If those flags are omitted, the app builds cleanly and makes zero telemetry calls even if toggled.)*

### 5. Verify with `curl` (heartbeat, RLS lockout, and opt-out)
Replace `YOUR_PROJECT_REF` and `YOUR_PUBLISHABLE_OR_ANON_KEY`:

```sh
# 1) Send a synthetic heartbeat (expect HTTP 200 {"ok":true})
curl -i -X POST "https://YOUR_PROJECT_REF.supabase.co/functions/v1/telemetry-heartbeat" \
  -H "Content-Type: application/json" \
  -H "apikey: YOUR_PUBLISHABLE_OR_ANON_KEY" \
  -d '{
    "install_id": "00000000-0000-4000-8000-000000000001",
    "platform": "android",
    "os_version": "Android 15",
    "device_model": "Test Device",
    "app_version": "1.0.0+1"
  }'

# 2) Confirm anon CANNOT read telemetry_active_devices (expect [] or HTTP 401/403)
curl -i "https://YOUR_PROJECT_REF.supabase.co/rest/v1/telemetry_active_devices?select=*" \
  -H "apikey: YOUR_PUBLISHABLE_OR_ANON_KEY" \
  -H "Authorization: Bearer YOUR_PUBLISHABLE_OR_ANON_KEY"

# 3) Clean up synthetic row via opt-out DELETE (expect HTTP 200 {"ok":true})
curl -i -X DELETE "https://YOUR_PROJECT_REF.supabase.co/functions/v1/telemetry-heartbeat" \
  -H "Content-Type: application/json" \
  -H "apikey: YOUR_PUBLISHABLE_OR_ANON_KEY" \
  -d '{
    "install_id": "00000000-0000-4000-8000-000000000001",
    "action": "opt_out"
  }'
```

### 6. Open the Live Admin Dashboard
- **Files:** [admin/index.html](admin/index.html), [admin/styles.css](admin/styles.css), [admin/admin.js](admin/admin.js)
- Host `admin/` behind a private route (or open it over a local HTTP server such as `python3 -m http.server 8080 --directory admin` and visit `http://localhost:8080`).
- Sign in with the admin email/password added to `public.admin_users`. Non-admin users are immediately blocked by `is_admin()` and Postgres RLS.
- Never place `service_role` keys or admin passwords in `admin/admin.js` or commit them to Git.
