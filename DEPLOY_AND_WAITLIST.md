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
- [ ] Submit a real email in the hero form and confirm it arrives.
- [ ] Click **Download Free Template (.md)** and verify the file opens cleanly.
- [ ] Open the live URL on your phone to confirm mobile layout looks crisp.
