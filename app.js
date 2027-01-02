/**
 * consistently.app — Landing Page & Waitlist
 *
 * Supabase connection:
 * 1. Run supabase-schema.sql in your Supabase SQL Editor.
 * 2. Paste your Project URL and Publishable / anon key below.
 *    (Supabase Dashboard -> Project Settings -> API)
 *
 * Note: The anon/publishable key is safe in frontend code ONLY because
 * supabase-schema.sql enables RLS with an INSERT-only policy.
 * Until these are filled in, signups save locally in localStorage.
 */
const SUPABASE_CONFIG = {
  url: "https://rthxhztaptmdaizanzry.supabase.co", // e.g. "https://xyzcompany.supabase.co"
  anonKey: "sb_publishable_-iVButmCo-rp3VRjaNm4mw_nagxTb6p", // e.g. "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..." or "sb_publishable_..."
  table: "waitlist",
};

const STORAGE_KEYS = {
  habits: "consistently_demo_habits_v1",
  waitlist: "consistently_waitlist_v1",
};

const DEFAULT_HABITS = [
  { id: "code", name: "Code / Full-stack practice", tag: "60m", done: true },
  { id: "study", name: "College study / Exam prep", tag: "2h", done: true },
  { id: "gym", name: "Gym / Workout", tag: "45m", done: false },
  { id: "read", name: "Read / Learn", tag: "20m", done: true },
  { id: "sleep", name: "Sleep before 12:30 AM", tag: "rest", done: false },
];

// Deterministic 12x7-ish (60-cell, 5 rows x 12 cols) sample heatmap history
const BASE_HEATMAP = [
  2, 3, 4, 3, 1, 2, 4, 4, 3, 2, 4, 3,
  3, 4, 4, 2, 0, 3, 3, 4, 4, 3, 3, 4,
  1, 2, 3, 4, 2, 2, 4, 3, 2, 4, 4, 3,
  2, 4, 3, 3, 1, 3, 2, 4, 4, 3, 2, 4,
  3, 3, 4, 4, 2, 1, 3, 4, 3, 4, 4, 0, // last cell is updated live for today
];

const ROADMAP_PHASES = {
  foundation: [
    {
      status: "done",
      label: "Done",
      title: "Brand & landing page",
      desc: "Locked consistently.app, clean waitlist site, and interactive habit heatmap preview.",
    },
    {
      status: "in-progress",
      label: "In progress",
      title: "First 10 Shorts batch",
      desc: "Faceless build-in-public clips documenting setup, design choices, and daily routine.",
    },
    {
      status: "done",
      label: "Done",
      title: "Free starter template",
      desc: "Instant downloadable 30-day Markdown checklist used as the day-one lead magnet.",
    },
  ],
  build: [
    {
      status: "upcoming",
      label: "Upcoming",
      title: "Weekly app progress",
      desc: "Build the core habit tracker MVP with auth, streaks, and shareable heatmaps.",
    },
    {
      status: "upcoming",
      label: "Upcoming",
      title: "Paid template pack",
      desc: "Launch a focused pack (Notion + printable PDF + AKTU student planner) for ₹49–199.",
    },
    {
      status: "upcoming",
      label: "Upcoming",
      title: "Grow waitlist to 100+",
      desc: "Convert Shorts viewers into email/WhatsApp subscribers before opening the beta.",
    },
  ],
  beta: [
    {
      status: "upcoming",
      label: "Upcoming",
      title: "Release MVP to 20–50 beta users",
      desc: "Invite early waitlist members from YouTube, Instagram, and campus to test daily.",
    },
    {
      status: "upcoming",
      label: "Upcoming",
      title: "30-day public challenge",
      desc: "Run a group accountability sprint inside Consistently and share weekly stats.",
    },
    {
      status: "upcoming",
      label: "Upcoming",
      title: "Founder's lifetime deal",
      desc: "Open a limited early-supporter offer and collect real testimonials.",
    },
  ],
};

function loadHabits() {
  try {
    const raw = localStorage.getItem(STORAGE_KEYS.habits);
    if (!raw) return DEFAULT_HABITS.map((h) => ({ ...h }));
    const parsed = JSON.parse(raw);
    if (!Array.isArray(parsed) || parsed.length === 0) {
      return DEFAULT_HABITS.map((h) => ({ ...h }));
    }
    return parsed;
  } catch {
    return DEFAULT_HABITS.map((h) => ({ ...h }));
  }
}

function saveHabits(habits) {
  try {
    localStorage.setItem(STORAGE_KEYS.habits, JSON.stringify(habits));
  } catch {
    // ignore storage errors
  }
}

let habits = loadHabits();

function getCompletionLevel(doneCount, total) {
  if (doneCount === 0) return 0;
  const ratio = doneCount / total;
  if (ratio <= 0.25) return 1;
  if (ratio <= 0.5) return 2;
  if (ratio < 1) return 3;
  return 4;
}

function renderHabitDemo() {
  const habitList = document.getElementById("habitList");
  const completionText = document.getElementById("completionText");
  const progressFill = document.getElementById("progressFill");
  const streakCount = document.getElementById("streakCount");
  const heatmapGrid = document.getElementById("heatmapGrid");

  if (!habitList || !heatmapGrid) return;

  const total = habits.length;
  const doneCount = habits.filter((h) => h.done).length;
  const pct = Math.round((doneCount / total) * 100);
  const todayLevel = getCompletionLevel(doneCount, total);

  habitList.innerHTML = habits
    .map(
      (habit) => `
      <button
        type="button"
        class="habit-item ${habit.done ? "done" : ""}"
        data-habit-id="${habit.id}"
        aria-pressed="${habit.done}"
      >
        <span class="habit-left">
          <span class="checkbox" aria-hidden="true">${habit.done ? "✓" : ""}</span>
          <span class="habit-name">${habit.name}</span>
        </span>
        <span class="habit-tag">${habit.tag}</span>
      </button>
    `
    )
    .join("");

  habitList.querySelectorAll(".habit-item").forEach((btn) => {
    btn.addEventListener("click", () => {
      const id = btn.dataset.habitId;
      habits = habits.map((h) => (h.id === id ? { ...h, done: !h.done } : h));
      saveHabits(habits);
      renderHabitDemo();
    });
  });

  if (completionText) completionText.textContent = `${pct}% (${doneCount}/${total})`;
  if (progressFill) progressFill.style.width = `${pct}%`;
  if (streakCount) streakCount.textContent = String(doneCount > 0 ? 14 : 13);

  const cells = BASE_HEATMAP.slice();
  cells[cells.length - 1] = todayLevel;

  heatmapGrid.innerHTML = cells
    .map((level, idx) => {
      const isToday = idx === cells.length - 1;
      const title = isToday
        ? `Today: ${doneCount}/${total} habits done`
        : `Past day · intensity ${level}/4`;
      return `<span class="cell l${level}${isToday ? " today" : ""}" title="${title}"></span>`;
    })
    .join("");
}

function renderRoadmap(phaseKey) {
  const panel = document.getElementById("phasePanel");
  if (!panel) return;
  const items = ROADMAP_PHASES[phaseKey] || ROADMAP_PHASES.foundation;
  panel.innerHTML = items
    .map(
      (item) => `
      <article class="milestone-card">
        <span class="milestone-status ${item.status}">${item.label}</span>
        <h3>${item.title}</h3>
        <p>${item.desc}</p>
      </article>
    `
    )
    .join("");
}

function initRoadmapTabs() {
  const tabs = document.querySelectorAll(".phase-tab");
  if (!tabs.length) return;

  tabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      tabs.forEach((t) => {
        t.classList.remove("active");
        t.setAttribute("aria-selected", "false");
      });
      tab.classList.add("active");
      tab.setAttribute("aria-selected", "true");
      renderRoadmap(tab.dataset.phase);
    });
  });

  renderRoadmap("foundation");
}

function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}

function saveLocalWaitlistEntry(entry) {
  let list = [];
  try {
    const raw = localStorage.getItem(STORAGE_KEYS.waitlist);
    if (raw) list = JSON.parse(raw);
    if (!Array.isArray(list)) list = [];
  } catch {
    list = [];
  }

  const existingIndex = list.findIndex(
    (item) => item.email.toLowerCase() === entry.email.toLowerCase()
  );
  if (existingIndex >= 0) {
    list[existingIndex] = { ...list[existingIndex], ...entry };
    try {
      localStorage.setItem(STORAGE_KEYS.waitlist, JSON.stringify(list));
    } catch {
      // ignore
    }
    return { alreadyJoined: true, position: existingIndex + 1 };
  }

  list.push(entry);
  try {
    localStorage.setItem(STORAGE_KEYS.waitlist, JSON.stringify(list));
  } catch {
    // ignore
  }
  return { alreadyJoined: false, position: list.length };
}

function isSupabaseConfigured() {
  return Boolean(
    SUPABASE_CONFIG.url.trim() && SUPABASE_CONFIG.anonKey.trim()
  );
}

async function submitToSupabase(payload) {
  const baseUrl = SUPABASE_CONFIG.url.trim().replace(/\/+$/, "");
  const endpoint = `${baseUrl}/rest/v1/${SUPABASE_CONFIG.table}`;

  const row = {
    email: payload.email.trim().toLowerCase(),
    goal: payload.goal || "all",
    whatsapp: payload.whatsapp ? payload.whatsapp.trim() : "",
    source: payload.source || "landing_page",
    created_at: payload.createdAt || new Date().toISOString(),
  };

  const apiKey = SUPABASE_CONFIG.anonKey.trim();
  const headers = {
    apikey: apiKey,
    "Content-Type": "application/json",
    Prefer: "return=minimal",
  };
  if (apiKey.startsWith("eyJ")) {
    headers.Authorization = `Bearer ${apiKey}`;
  }

  const res = await fetch(endpoint, {
    method: "POST",
    headers,
    body: JSON.stringify(row),
  });

  if (res.ok) {
    return { alreadyJoined: false, synced: true };
  }

  let errorBody = null;
  try {
    errorBody = await res.json();
  } catch {
    // ignore non-JSON body
  }

  // Unique constraint violation on email (Postgres 23505 / PostgREST 409)
  if (res.status === 409 || errorBody?.code === "23505") {
    return { alreadyJoined: true, synced: true };
  }

  const message =
    errorBody?.message || `Supabase returned status ${res.status}`;
  throw new Error(message);
}

async function submitWaitlist(payload) {
  if (isSupabaseConfigured()) {
    const result = await submitToSupabase(payload);
    saveLocalWaitlistEntry(payload);
    return result;
  }

  const localResult = saveLocalWaitlistEntry(payload);
  return { ...localResult, synced: false };
}

function initWaitlistForms() {
  const heroForm = document.getElementById("heroWaitlistForm");
  const heroEmail = document.getElementById("heroEmail");
  const heroNote = document.getElementById("heroFormNote");

  if (heroForm && heroEmail && heroNote) {
    heroForm.addEventListener("submit", async (e) => {
      e.preventDefault();
      const email = heroEmail.value.trim();
      if (!isValidEmail(email)) {
        heroNote.className = "form-note error";
        heroNote.textContent = "Please enter a valid email address.";
        heroEmail.focus();
        return;
      }

      const btn = heroForm.querySelector("button[type='submit']");
      const originalText = btn ? btn.innerHTML : "";
      if (btn) {
        btn.disabled = true;
        btn.textContent = "Saving...";
      }

      try {
        const result = await submitWaitlist({
          email,
          goal: "all",
          source: "hero",
          createdAt: new Date().toISOString(),
        });
        heroNote.className = "form-note success";
        heroNote.textContent = result.alreadyJoined
          ? "You're already on the waitlist — check the free template below!"
          : "You're in! Scroll down to grab your free 30-day template.";
        heroForm.reset();
      } catch {
        heroNote.className = "form-note error";
        heroNote.textContent = "Something went wrong. Please try again in a moment.";
      } finally {
        if (btn) {
          btn.disabled = false;
          btn.innerHTML = originalText;
        }
      }
    });
  }

  const mainForm = document.getElementById("mainWaitlistForm");
  const mainEmail = document.getElementById("waitlistEmail");
  const mainGoal = document.getElementById("waitlistGoal");
  const mainWhatsapp = document.getElementById("waitlistWhatsapp");
  const mainFeedback = document.getElementById("mainFormFeedback");

  if (mainForm && mainEmail && mainFeedback) {
    mainForm.addEventListener("submit", async (e) => {
      e.preventDefault();
      const email = mainEmail.value.trim();
      if (!isValidEmail(email)) {
        mainFeedback.className = "form-feedback error";
        mainFeedback.textContent = "Please enter a valid email address.";
        mainEmail.focus();
        return;
      }

      const btn = mainForm.querySelector("button[type='submit']");
      const originalText = btn ? btn.textContent : "";
      if (btn) {
        btn.disabled = true;
        btn.textContent = "Joining...";
      }

      try {
        const result = await submitWaitlist({
          email,
          goal: mainGoal ? mainGoal.value : "all",
          whatsapp: mainWhatsapp ? mainWhatsapp.value.trim() : "",
          source: "waitlist_section",
          createdAt: new Date().toISOString(),
        });
        mainFeedback.className = "form-feedback success";
        mainFeedback.textContent = result.alreadyJoined
          ? "Updated your waitlist spot. We'll notify you as soon as beta opens."
          : "Spot reserved! You'll get early beta access when Consistently MVP opens.";
        mainForm.reset();
      } catch {
        mainFeedback.className = "form-feedback error";
        mainFeedback.textContent = "Couldn't submit right now. Please try again.";
      } finally {
        if (btn) {
          btn.disabled = false;
          btn.textContent = originalText;
        }
      }
    });
  }
}

function buildStarterTemplateMarkdown() {
  const rows = [];
  for (let day = 1; day <= 30; day += 1) {
    const label = `D${String(day).padStart(2, "0")}`;
    rows.push(`| ${label} | [ ] | [ ] | [ ] | [ ] | [ ] | 0/5 |`);
  }

  return `# Consistently — 30-Day Habit Starter Template

> Rule: Never miss twice. Built in public at consistently.app.

## Your Core 5 Habits
1. Code / Full-stack practice (60 min)
2. College study / Exam prep (2 hrs)
3. Gym / Workout (45 min)
4. Read / Learn (20 min)
5. Sleep before 12:30 AM

## 30-Day Check-In Matrix
| Day | Code | Study | Gym | Read | Sleep | Score |
|-----|------|-------|-----|------|-------|-------|
${rows.join("\n")}

## Weekly Reflection (Complete Every Sunday)
### Week 1
- Best streak day:
- Biggest distraction:
- One tweak for next week:

### Week 2
- Best streak day:
- Biggest distraction:
- One tweak for next week:

### Week 3
- Best streak day:
- Biggest distraction:
- One tweak for next week:

### Week 4
- Best streak day:
- Biggest distraction:
- Final 30-day score (out of 150):
`;
}

function initTemplateDownload() {
  const btn = document.getElementById("downloadTemplateBtn");
  const note = document.getElementById("downloadNote");
  if (!btn) return;

  btn.addEventListener("click", () => {
    const content = buildStarterTemplateMarkdown();
    const blob = new Blob([content], { type: "text/markdown;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = "consistently-30-day-habit-tracker.md";
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);

    if (note) {
      note.className = "form-note success";
      note.textContent = "Downloaded! Open it in Notion, Obsidian, or any Markdown editor.";
    }
  });
}

function detectVisitorOS() {
  const hint = (
    navigator.userAgentData?.platform ||
    navigator.platform ||
    navigator.userAgent ||
    ""
  ).toLowerCase();
  const ua = (navigator.userAgent || "").toLowerCase();

  if (ua.includes("android")) return "android";
  if (ua.includes("iphone") || ua.includes("ipad") || ua.includes("ipod")) {
    return "ios";
  }
  if (hint.includes("mac") || ua.includes("mac os")) return "macos";
  if (hint.includes("win") || ua.includes("windows")) return "windows";
  if (hint.includes("linux") || ua.includes("linux")) return "linux";
  return "android";
}

function osLabel(osKey) {
  switch (osKey) {
    case "android":
      return "Android";
    case "macos":
      return "macOS";
    case "windows":
      return "Windows";
    case "linux":
      return "Linux";
    case "ios":
      return "iOS";
    default:
      return "Your Device";
  }
}

const LATEST_RELEASE_FALLBACK_URL =
  "https://github.com/abhaykumarbauddha-prog/Consistently.app/releases/latest";

async function loadVersionManifest() {
  try {
    const res = await fetch(`./version.json?t=${Date.now()}`, {
      cache: "no-store",
    });
    if (!res.ok) return null;
    const data = await res.json();
    if (!data || typeof data.latest_version !== "string" || !data.latest_version.trim()) {
      return null;
    }
    return data;
  } catch {
    return null;
  }
}

function formatPublishedDate(iso) {
  if (!iso) return "";
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "";
  return d.toLocaleDateString("en-IN", {
    year: "numeric",
    month: "short",
    day: "numeric",
  });
}

function applyManifestAndOS(manifest) {
  const os = detectVisitorOS();
  const titleEl = document.getElementById("downloadVersionTitle");
  const publishedEl = document.getElementById("downloadPublishedAt");
  const heroBadgeEl = document.getElementById("heroVersionBadge");
  const errorWrap = document.getElementById("downloadErrorWrap");
  const downloadGrid = document.getElementById("downloadGrid");
  const heroBtn = document.getElementById("heroDownloadBtn");
  const allBtn = document.getElementById("heroAllPlatformsBtn");

  if (!manifest) {
    if (titleEl) titleEl.textContent = "Latest release";
    if (publishedEl) publishedEl.textContent = "";
    if (heroBadgeEl) heroBadgeEl.textContent = "Latest";
    if (errorWrap) errorWrap.hidden = false;
    if (downloadGrid) downloadGrid.hidden = true;
    if (heroBtn) {
      heroBtn.textContent = "View Latest Release on GitHub";
      heroBtn.setAttribute("href", LATEST_RELEASE_FALLBACK_URL);
      heroBtn.setAttribute("target", "_blank");
      heroBtn.setAttribute("rel", "noopener noreferrer");
    }
    return;
  }

  if (errorWrap) errorWrap.hidden = true;
  if (downloadGrid) downloadGrid.hidden = false;

  const version = manifest.latest_version.trim();
  const platforms = manifest.platforms || {};
  const publishedDate = formatPublishedDate(manifest.published_at);

  if (titleEl) titleEl.textContent = `Latest: v${version}`;
  if (publishedEl) {
    publishedEl.textContent = publishedDate ? ` (${publishedDate})` : "";
  }
  if (heroBadgeEl) heroBadgeEl.textContent = `Latest: v${version}`;

  if (heroBtn) {
    if (os === "ios") {
      heroBtn.textContent = "iOS Coming Soon — Get Notified ↓";
      heroBtn.setAttribute("href", "#waitlist");
      heroBtn.removeAttribute("target");
      heroBtn.removeAttribute("rel");
      if (allBtn) allBtn.textContent = "Android & Desktop downloads";
    } else {
      const targetUrl = platforms[os]?.download_url || LATEST_RELEASE_FALLBACK_URL;
      heroBtn.textContent = `Download v${version} for ${osLabel(os)} — Free ↓`;
      heroBtn.setAttribute("href", targetUrl);
      if (targetUrl.startsWith("https://")) {
        heroBtn.setAttribute("rel", "noopener noreferrer");
      }
    }
  }

  // Highlight visitor's detected OS card
  document.querySelectorAll(".download-card").forEach((card) => {
    if (card.getAttribute("data-platform") === os) {
      card.classList.add("highlighted");
    }
  });

  // Hydrate each platform card from version.json
  ["android", "macos", "windows", "linux"].forEach((key) => {
    const p = platforms[key];
    const link = document.querySelector(`[data-link="${key}"]`);
    const meta = document.querySelector(`[data-meta="${key}"]`);
    if (!p || !p.download_url) {
      if (link) link.setAttribute("href", LATEST_RELEASE_FALLBACK_URL);
      if (meta) meta.textContent = "Unavailable — see GitHub Releases";
      return;
    }

    if (link) {
      link.setAttribute("href", p.download_url);
      if (p.file_name) {
        link.setAttribute("title", p.file_name);
      }
    }

    if (meta) {
      const sizeText = p.size_mb ? `${p.size_mb} MB` : "Direct release";
      meta.textContent = `v${version} • ${sizeText}`;
    }

    if (p.sha256) {
      const wrap = document.querySelector(`[data-checksum-wrap="${key}"]`);
      const code = document.querySelector(`[data-checksum="${key}"]`);
      const copyBtn = document.querySelector(`[data-copy="${key}"]`);
      if (wrap && code) {
        code.textContent = `SHA-256: ${p.sha256}`;
        wrap.hidden = false;
      }
      if (copyBtn) {
        copyBtn.addEventListener("click", async () => {
          try {
            await navigator.clipboard.writeText(p.sha256);
            copyBtn.textContent = "Copied!";
            setTimeout(() => {
              copyBtn.textContent = "Copy SHA-256";
            }, 1800);
          } catch {
            copyBtn.textContent = "Copy failed";
          }
        });
      }
    }
  });

  // Render What's New bullets
  const notes = Array.isArray(manifest.release_notes)
    ? manifest.release_notes
    : [];
  const whatsNewWrap = document.getElementById("whatsNewWrap");
  const whatsNewList = document.getElementById("whatsNewList");
  const whatsNewVersion = document.getElementById("whatsNewVersion");
  if (notes.length > 0 && whatsNewWrap && whatsNewList) {
    if (whatsNewVersion) whatsNewVersion.textContent = `v${version}`;
    whatsNewList.innerHTML = "";
    notes.forEach((note) => {
      const li = document.createElement("li");
      li.textContent = note;
      whatsNewList.appendChild(li);
    });
    whatsNewWrap.hidden = false;
  }
}

document.addEventListener("DOMContentLoaded", async () => {
  const yearEl = document.getElementById("year");
  if (yearEl) yearEl.textContent = String(new Date().getFullYear());

  renderHabitDemo();
  initRoadmapTabs();
  initWaitlistForms();
  initTemplateDownload();

  const manifest = await loadVersionManifest();
  applyManifestAndOS(manifest);
});
