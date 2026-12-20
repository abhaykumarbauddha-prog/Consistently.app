# Opt-In AI Features Design (Phase 12)

> **Status:** DESIGN ONLY — awaiting user approval before writing any AI client code or backend proxy.

---

## 1. Core Privacy & Security Guarantees

1. **Opt-in only (off by default):** AI features stay disabled (`SettingKeys.aiEnabled = 'false'`) until the user explicitly accepts the consent screen.
2. **Transparent consent screen:** Explains in plain words **exactly what leaves the device**:
   - *Natural-language add:* only the single short text line you type (max 160 chars).
   - *Weekly review:* aggregated counts only (completion rates, streak numbers, best/worst weekday). **Never** habit `note`s, `why_note`s, email, or WhatsApp.
   - *Tiny-habit suggestions:* habit type, target value, and recent completion % only.
3. **Zero AI API keys in the Flutter app:** The client never calls OpenAI/Gemini/Anthropic directly. Every request goes through our own minimal Node.js backend (`AI_BACKEND_URL` supplied via `--dart-define`).
4. **Offline-safe:** When offline or disabled, the entire habit tracker continues working normally with zero errors.

---

## 2. Minimal Node.js Backend Proxy

### Endpoints
- `POST /v1/ai/parse-habit` — converts natural language (e.g., `"gym Mon/Wed/Fri 6am"`) into a strict habit draft JSON.
- `POST /v1/ai/weekly-review` — returns a concise 3-part review (`worked`, `slipped`, `oneSuggestion`).
- `POST /v1/ai/tiny-habit` — returns a smaller version of a struggling habit.

### Guardrails
- **Auth:** Requires valid Supabase user JWT (`Authorization: Bearer <jwt>`), verified server-side.
- **Rate limiting:** e.g., `20 requests / hour / user` (HTTP `429` with `Retry-After`).
- **Input size limits:** JSON body capped at `8 KB`; `text` field capped at `160` characters.
- **Timeouts:** Server aborts upstream LLM calls after `15s` and returns HTTP `504`.
- **Logging:** Do **not** log user prompt contents or response bodies in production.

---

## 3. Strict JSON Schema Validation (Client-Side)

Every response from the backend is validated **before** the UI renders or saves anything:

### `parse-habit` response schema
```json
{
  "name": "Gym",
  "type": "yes_no",
  "targetValue": null,
  "scheduleType": "weekdays",
  "scheduleDays": [1, 3, 5],
  "reminderTime": "06:00"
}
```
Validation rules (enforced in pure Dart `AiResponseValidator`):
- `name`: non-empty string, `1..40` chars.
- `type`: must be one of `'yes_no' | 'count' | 'timed'`.
- `targetValue`: `null` for `yes_no`; positive integer `1..1440` for `count`/`timed`.
- `scheduleType`: must be one of `'daily' | 'weekdays' | 'times_per_week'`.
- `scheduleDays`: list of unique ints `1..7` (non-empty when `weekdays`).
- `reminderTime`: optional `"HH:mm"` matching `^([01]\d|2[0-3]):([0-5]\d)$`.

If **any** check fails:
- Show a friendly error message (*"Couldn't understand that habit draft — please try phrasing it differently or add it manually."*).
- **Never** write unvalidated AI output to Drift.

---

## 4. Preview & Confirmation UX

- AI-created habits open the existing Phase 4 **HabitFormView** pre-populated with the validated draft.
- The user reviews, edits if desired, and taps **Create habit** explicitly before any row is inserted into SQLite.

---

## 5. Implementation Plan (Only After Approval)

1. Pure-Dart `AiClient` interface, response DTOs, and strict `AiResponseValidator`.
2. Opt-in consent flag (`SettingKeys.aiEnabled`, default `false`).
3. Unit tests using a **fake AI client** covering:
   - Valid natural-language habit draft passes validation and populates preview.
   - Invalid enum, oversized name, out-of-range weekday, or malformed JSON is rejected cleanly without touching DB.
   - Disabled opt-in flag prevents any AI client call.
   - Minimum-data payload test confirms zero `note` / `whyNote` fields are serialized.
