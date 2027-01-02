/**
 * Consistently Live Admin Dashboard (Privacy-First)
 * Uses ONLY the public anon key + Supabase Auth + RLS admin_users check.
 * NEVER put service_role keys in this file.
 */
const ADMIN_SUPABASE_CONFIG = {
  url: "https://rthxhztaptmdaizanzry.supabase.co",
  anonKey: "sb_publishable_-iVButmCo-rp3VRjaNm4mw_nagxTb6p",
};

const client = window.supabase.createClient(
  ADMIN_SUPABASE_CONFIG.url,
  ADMIN_SUPABASE_CONFIG.anonKey,
);

let realtimeChannel = null;
let pollingTimer = null;
let cachedDevices = [];

function formatIst(isoOrDate) {
  const date = isoOrDate ? new Date(isoOrDate) : new Date();
  if (Number.isNaN(date.getTime())) return "—";
  return (
    date.toLocaleString("en-IN", {
      timeZone: "Asia/Kolkata",
      day: "2-digit",
      month: "short",
      hour: "2-digit",
      minute: "2-digit",
      second: "2-digit",
      hour12: true,
    }) + " IST"
  );
}

function setConnectionStatus(mode, label) {
  const badge = document.getElementById("liveBadge");
  const text = document.getElementById("liveStatusText");
  if (!badge || !text) return;
  badge.classList.remove("polling", "offline");
  if (mode === "polling") badge.classList.add("polling");
  if (mode === "offline") badge.classList.add("offline");
  text.textContent = label;
}

function setMetricValue(id, value, hasAnyDevices) {
  const el = document.getElementById(id);
  if (!el) return;
  if (!hasAnyDevices) {
    el.textContent = "No data yet";
    el.classList.add("empty-text");
    return;
  }
  el.classList.remove("empty-text");
  el.textContent = String(value ?? 0);
}

const loginView = document.getElementById("loginView");
const unauthView = document.getElementById("unauthorizedView");
const dashView = document.getElementById("dashboardView");
const loginError = document.getElementById("loginError");

function showView(view) {
  loginView.hidden = view !== "login";
  unauthView.hidden = view !== "unauthorized";
  dashView.hidden = view !== "dashboard";
}

function escapeText(value) {
  return String(value ?? "");
}

function renderBars(containerId, rows, labelKey) {
  const el = document.getElementById(containerId);
  if (!el) return;
  el.innerHTML = "";
  if (!rows || rows.length === 0) {
    const empty = document.createElement("p");
    empty.className = "muted small";
    empty.textContent = "No opt-in data yet.";
    el.appendChild(empty);
    return;
  }

  const total = rows.reduce((sum, r) => sum + Number(r.device_count || 0), 0) || 1;
  rows.forEach((row) => {
    const count = Number(row.device_count || 0);
    const pct = Math.round((count / total) * 100);

    const wrap = document.createElement("div");
    wrap.className = "bar-row";

    const meta = document.createElement("div");
    meta.className = "bar-meta";
    const nameSpan = document.createElement("span");
    nameSpan.textContent = escapeText(row[labelKey]);
    const valSpan = document.createElement("span");
    valSpan.textContent = `${count} (${pct}%)`;
    meta.append(nameSpan, valSpan);

    const track = document.createElement("div");
    track.className = "bar-track";
    const fill = document.createElement("div");
    fill.className = "bar-fill";
    fill.style.width = `${pct}%`;
    track.appendChild(fill);

    wrap.append(meta, track);
    el.appendChild(wrap);
  });
}

function renderGeoTable(rows) {
  const tbody = document.getElementById("geoTableBody");
  if (!tbody) return;
  tbody.innerHTML = "";
  if (!rows || rows.length === 0) {
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 3;
    td.className = "muted";
    td.textContent = "No opt-in data yet.";
    tr.appendChild(td);
    tbody.appendChild(tr);
    return;
  }
  rows.forEach((row) => {
    const tr = document.createElement("tr");
    const tdCountry = document.createElement("td");
    tdCountry.textContent = escapeText(row.country_code);
    const tdRegion = document.createElement("td");
    tdRegion.textContent = escapeText(row.region);
    const tdCount = document.createElement("td");
    tdCount.className = "num";
    tdCount.textContent = String(row.device_count || 0);
    tr.append(tdCountry, tdRegion, tdCount);
    tbody.appendChild(tr);
  });
}

function renderDevicesTable() {
  const tbody = document.getElementById("devicesTableBody");
  if (!tbody) return;
  const filter = document.getElementById("platformFilter")?.value || "all";
  const query = (document.getElementById("deviceSearch")?.value || "")
    .trim()
    .toLowerCase();

  const filtered = cachedDevices.filter((row) => {
    if (filter !== "all" && row.platform !== filter) return false;
    if (query && !String(row.device_model || "").toLowerCase().includes(query)) {
      return false;
    }
    return true;
  });

  tbody.innerHTML = "";
  if (filtered.length === 0) {
    const tr = document.createElement("tr");
    const td = document.createElement("td");
    td.colSpan = 4;
    td.className = "muted";
    td.textContent = "No matching devices.";
    tr.appendChild(td);
    tbody.appendChild(tr);
    return;
  }

  filtered.forEach((row) => {
    const tr = document.createElement("tr");
    const tdModel = document.createElement("td");
    tdModel.textContent = escapeText(row.device_model);
    const tdOs = document.createElement("td");
    tdOs.textContent = escapeText(row.platform);
    const tdLive = document.createElement("td");
    tdLive.className = "num";
    tdLive.textContent = String(row.live_count || 0);
    const tdTotal = document.createElement("td");
    tdTotal.className = "num";
    tdTotal.textContent = String(row.device_count || 0);
    tr.append(tdModel, tdOs, tdLive, tdTotal);
    tbody.appendChild(tr);
  });
}

async function refreshMetrics() {
  const [summary, osRes, verRes, geoRes, devRes] = await Promise.all([
    client.rpc("get_admin_telemetry_summary"),
    client.rpc("get_admin_os_breakdown"),
    client.rpc("get_admin_version_breakdown"),
    client.rpc("get_admin_geo_breakdown"),
    client.rpc("get_admin_device_models"),
  ]);

  if (summary.error) {
    const unauthMsg = document.getElementById("unauthMessage");
    const unauthErr = document.getElementById("unauthError");
    if (unauthMsg) {
      unauthMsg.textContent = "Failed to load admin telemetry metrics.";
    }
    if (unauthErr) {
      unauthErr.textContent = `RPC error (${summary.error.code || "unknown"}): ${summary.error.message}`;
      unauthErr.hidden = false;
    }
    showView("unauthorized");
    return;
  }

  const s = summary.data || {};
  const hasDevices = Number(s.total_devices ?? 0) > 0;
  setMetricValue("kpiLiveNow", s.live_now, hasDevices);
  setMetricValue("kpiTodayIst", s.today_ist_devices, hasDevices);
  setMetricValue("kpiDau", s.dau_24h, hasDevices);
  setMetricValue("kpiWau", s.wau_7d, hasDevices);
  setMetricValue("kpiMau", s.mau_30d, hasDevices);

  const waitlistEl = document.getElementById("kpiWaitlist");
  if (waitlistEl) {
    const wCount = Number(s.total_waitlist ?? 0);
    waitlistEl.textContent = wCount > 0 ? String(wCount) : "No data yet";
    waitlistEl.classList.toggle("empty-text", wCount === 0);
  }

  // Ingestion Health panel
  const lastHbEl = document.getElementById("healthLastHeartbeat");
  if (lastHbEl) {
    lastHbEl.textContent = s.last_heartbeat_at
      ? formatIst(s.last_heartbeat_at)
      : "No heartbeats yet";
  }
  const new24El = document.getElementById("healthNew24h");
  if (new24El) new24El.textContent = String(s.new_devices_24h ?? 0);
  const err24El = document.getElementById("healthErrors24h");
  if (err24El) err24El.textContent = String(s.edge_errors_24h ?? 0);

  // Server-side GitHub Release downloads (no token in browser)
  await refreshReleaseDownloads();

  renderBars("osBars", osRes.data || [], "platform");
  renderBars("versionBars", verRes.data || [], "app_version");
  renderGeoTable(geoRes.data || []);
  cachedDevices = devRes.data || [];
  renderDevicesTable();

  const breakdownErr =
    osRes.error || verRes.error || geoRes.error || devRes.error;
  document.getElementById("lastUpdated").textContent = breakdownErr
    ? `Partial update error: ${breakdownErr.message}`
    : `Last updated: ${formatIst()}`;
}

async function refreshReleaseDownloads() {
  const el = document.getElementById("kpiDownloads");
  if (!el) return;
  try {
    const { data: sessionData } = await client.auth.getSession();
    const token = sessionData?.session?.access_token;
    if (!token) return;
    const res = await fetch(
      `${ADMIN_SUPABASE_CONFIG.url}/functions/v1/admin-release-stats`,
      {
        headers: {
          apikey: ADMIN_SUPABASE_CONFIG.anonKey,
          Authorization: `Bearer ${token}`,
        },
      },
    );
    if (!res.ok) {
      el.textContent = "Unavailable";
      el.classList.add("empty-text");
      return;
    }
    const payload = await res.json();
    el.classList.remove("empty-text");
    el.textContent = String(payload.total_downloads ?? 0);
  } catch {
    el.textContent = "Unavailable";
    el.classList.add("empty-text");
  }
}

function startPollingFallback() {
  if (pollingTimer) return;
  setConnectionStatus("polling", "Polling (60s fallback)");
  pollingTimer = setInterval(() => refreshMetrics(), 60000);
}

function stopPollingFallback() {
  if (pollingTimer) {
    clearInterval(pollingTimer);
    pollingTimer = null;
  }
}

function startRealtime() {
  if (realtimeChannel) return;
  setConnectionStatus("polling", "Connecting...");
  realtimeChannel = client
    .channel("telemetry-live")
    .on(
      "postgres_changes",
      { event: "*", schema: "public", table: "telemetry_active_devices" },
      () => refreshMetrics(),
    )
    .subscribe((status) => {
      if (status === "SUBSCRIBED") {
        stopPollingFallback();
        setConnectionStatus("realtime", "Realtime: Connected");
      } else if (
        status === "CHANNEL_ERROR" ||
        status === "TIMED_OUT" ||
        status === "CLOSED"
      ) {
        startPollingFallback();
      }
    });
}

function stopRealtime() {
  stopPollingFallback();
  if (realtimeChannel) {
    client.removeChannel(realtimeChannel);
    realtimeChannel = null;
  }
  setConnectionStatus("offline", "Disconnected");
}

async function enterIfAdmin() {
  const { data: userRes } = await client.auth.getUser();
  const signedInEmail = userRes?.user?.email || "this account";
  const unauthMsg = document.getElementById("unauthMessage");
  const unauthErr = document.getElementById("unauthError");

  const { data: isAdmin, error } = await client.rpc("is_admin");
  if (error || !isAdmin) {
    stopRealtime();
    if (unauthMsg) {
      unauthMsg.textContent = `Signed in as ${signedInEmail}, which is not listed in admin_users (or the admin RPC failed).`;
    }
    if (unauthErr) {
      if (error) {
        unauthErr.textContent = `RPC error: ${error.message}`;
        unauthErr.hidden = false;
      } else {
        unauthErr.textContent = "";
        unauthErr.hidden = true;
      }
    }
    showView("unauthorized");
    return;
  }
  showView("dashboard");
  await refreshMetrics();
  startRealtime();
}

document.getElementById("loginForm")?.addEventListener("submit", async (e) => {
  e.preventDefault();
  loginError.hidden = true;
  const email = document.getElementById("adminEmail").value.trim();
  const password = document.getElementById("adminPassword").value;

  const { error } = await client.auth.signInWithPassword({ email, password });
  if (error) {
    loginError.textContent = error.message;
    loginError.hidden = false;
    return;
  }
  await enterIfAdmin();
});

async function handleSignOut() {
  stopRealtime();
  await client.auth.signOut();
  showView("login");
}

document.getElementById("signOutBtn")?.addEventListener("click", handleSignOut);
document
  .getElementById("unauthSignOutBtn")
  ?.addEventListener("click", handleSignOut);
document.getElementById("refreshBtn")?.addEventListener("click", refreshMetrics);
document
  .getElementById("platformFilter")
  ?.addEventListener("change", renderDevicesTable);
document
  .getElementById("deviceSearch")
  ?.addEventListener("input", renderDevicesTable);

(async () => {
  const { data } = await client.auth.getSession();
  if (data.session) {
    await enterIfAdmin();
  } else {
    showView("login");
  }
})();
