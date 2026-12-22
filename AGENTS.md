# AGENTS.md — Consistently

Engineering guide and guardrails for **Consistently**, a minimal, offline-first habit tracker for Android, iOS, Windows, macOS, and Linux, built with Flutter.

> Read this file before starting any task. Do not write features beyond what is explicitly asked for in the current phase.

---

## Tech stack

- **Framework:** Flutter (stable) & Dart
- **State management:** Riverpod
- **Navigation:** `go_router`
- **Local database:** Drift + SQLite (offline-first; no network code in the MVP)
- **UI:** Material 3 (light, dark, and system themes; matches `consistentlyapp.vercel.app`)
- **Notifications:** `flutter_local_notifications`
- **CI / desktop builds:** GitHub Actions for Windows and Linux builds
- **Later phases only:** Supabase (optional sync), Node.js backend (opt-in AI), Razorpay (payments)

---

## Folder rules

Feature-first structure:

```text
lib/
  core/
    theme/
    routing/
    database/
    utils/
    widgets/
  features/
    <feature>/
      data/
      domain/
      presentation/
test/
  features/
    <feature>/
```

- Keep business logic (such as the streak engine) inside `domain/` as pure Dart so it is easy to unit test.
- Keep Drift tables, DAOs, and repository implementations inside `data/`.
- Keep screens, widgets, and view controllers inside `presentation/`.
- Keep shared design tokens, theme, router, and helpers inside `lib/core/`.

---

## Working rules

- Run `dart format`, `flutter analyze`, and `flutter test` before finishing any task.
- One feature / phase per branch, with small commits and clear messages.
- No features beyond what is asked.
- Keep docs (`AGENTS.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`) updated when decisions change.

---

## Accuracy rules (never skip)

1. Before coding, read `AGENTS.md`, `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md` and the current phase.
2. Never invent package names, versions or APIs. Add packages with `flutter pub add <name>` so the real version resolves. Before using an unfamiliar API, read its documentation on pub.dev or its source in the pub cache. If you cannot verify it, say so and ask me.
3. Never claim something ran or passed unless you actually ran it and saw the output. Report real command results.
4. Stay inside the current phase. Do not implement anything from a later phase. Write out-of-scope ideas to `docs/IDEAS.md` instead.
5. If a requirement is ambiguous or conflicts with the docs, stop and ask. Do not guess.
6. Never delete or weaken a test to make it pass. Do not change existing tested behavior without telling me.
7. Generated code (Drift, Riverpod generators) must come from `build_runner`, never hand-written.
8. Work on a branch named `phase-<N>-<name>`. Make small commits with clear messages.
9. If something cannot be tested in this environment (for example iOS without a Mac, or a platform I am not on), mark it **UNVERIFIED** in your report instead of assuming it works.
10. End every phase with a **DONE REPORT**:
    - Files changed
    - Commands run with real results
    - Acceptance criteria checked one by one (`pass`, `fail`, or `unverified`)
    - What is not done
    - Risks
    - Next recommended phase
11. After finishing every phase, **cross-check all completed phases** (`dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`, and code scan), fix any errors found, report the real results, and **wait for user approval before starting the next phase**.

---

## Feature-phase rules (apply to every phase from 13 onward)

1. Read the existing code first. Reuse existing repositories, providers, theme and patterns. Never duplicate streak or stats logic: call the Phase 2 engine.
2. Database changes: bump Drift `schemaVersion`, write a migration, never edit old migrations, and add a migration test that upgrades a seeded previous-version database without data loss.
3. Every new table has: `id` (client-generated UUID string), `created_at`, `updated_at`, nullable `deleted_at`. This keeps sync possible later. Add no network code.
4. Export/import: bump the export `schemaVersion`, include new tables, keep importing older versions, and extend the round-trip test. Delete-all-data must wipe the new tables (add a test).
5. Localization: every user-facing string goes in the ARB files for English and Hindi. Add new Hindi strings to `docs/L10N_REVIEW.md` as machine-drafted.
6. Accessibility: semantics labels, correct behavior at 200% text scale, never rely on color alone, and respect the platform's reduce-motion setting for animations.
7. No new packages unless truly needed. Add them with `flutter pub add`, read their documentation first, and justify each one. Prefer built-in Flutter.
8. Update `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md` and `CHANGELOG.md`. Put out-of-scope ideas in `docs/IDEAS.md`.
9. If a requirement is ambiguous or conflicts with existing behavior, STOP and ask.
10. Finish with a DONE REPORT: files changed, real command output (format, analyze, test), each acceptance criterion marked PASS, FAIL or UNVERIFIED, and what remains.
