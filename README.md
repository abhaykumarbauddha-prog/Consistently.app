# Consistently.app — Landing Page & Waitlist

A fast, dependency-free landing page and waitlist site for **Consistently**, a habit tracker built in public by a student developer.

## What's included

- **Hero + Waitlist Form** (`#heroWaitlistForm`)
- **Interactive Habit Check-in & Heatmap Preview** (`#demo`) — click habits to update completion %, streak count, and today's square live (persisted in `localStorage`)
- **Free 30-Day Habit Starter Template** (`#template`) — instant `.md` download generated right in the browser (works in Notion, Obsidian, or printed)
- **90-Day Build-in-Public Roadmap Tabs** (`#roadmap`)
- **Early Access & Pricing Preview** (`#pricing`) — Free tier, Founder's Lifetime Deal, and Student Packs (₹49–199)
- **Full Waitlist Form** (`#waitlist`) — captures email, primary habit goal, and optional WhatsApp number
- **FAQ Accordion** (`#faq`)

## Run locally

Because there are zero build dependencies, you can run it with any static server:

```bash
python3 -m http.server 8000 --bind 127.0.0.1
```

Then open `http://127.0.0.1:8000` (or `http://localhost:8000`).

## Connect a real waitlist backend

Open [app.js](app.js) and set `WAITLIST_ENDPOINT` at the top of the file to your POST endpoint (for example, **Formspree**, **Supabase Edge Function**, **Google Apps Script**, or your own API):

```js
const WAITLIST_ENDPOINT = "https://formspree.io/f/your-form-id";
```

Until set, submissions are stored locally in the visitor's browser (`localStorage`) so you can test the entire flow right away.

## Customize links

In [index.html](index.html), replace the placeholder social URLs inside `.social-links` with your actual YouTube, Instagram, and X handles.

## Deploy for free

Drop this folder onto **Vercel**, **Netlify**, **Cloudflare Pages**, or **GitHub Pages** — no build step required.
