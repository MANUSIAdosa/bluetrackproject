# AGENTS.md — BlueTrack

Permanent project context for BlueTrack. Read this before any code change. The original Word spec and Excel logbook are not required to understand scope.

## 1. Identity

- BlueTrack — Flutter/Dart mobile app: marine conservation + transparent donation platform (university group project).
- Core value is TRUST: every donation traceable, every project evidenced, grant selection public.
- **Staged development, week by week. Never build the whole app at once.**
- Communicate in Indonesian unless asked otherwise; code identifiers stay in English.

## 2. Scope boundary (non-negotiable)

**The current user request defines the implementation boundary.** The full page inventory is a product map, not permission to implement everything.

| Request | Implement |
| --- | --- |
| "Buat minggu 01" | Only Week 01 tasks |
| "Buat minggu 02" / "03" | Only that week |
| "Buat minggu 01-03" / "Buat subproyek 01" | Only SP01 (Weeks 01–03), nothing beyond |
| "Lanjut minggu berikutnya" | Next unfinished week, determined from task tracker + repo state |
| "Lanjut subproyek berikutnya" | Next unfinished subproject, from task tracker |

- Subproject week ranges only (no task details exist in this context): SP02 = Weeks 4–5, SP03 = Weeks 6–8, UTS, SP04 = Weeks 9–11, SP05 = Weeks 12–13, SP06 = Weeks 14–16, UAS. **Never invent later subproject assignments — ask the user for the breakdown.**
- Do not auto-implement: all P00–P17, Release 2, a backend, a framework change, architecture rewrites, unrelated features, deleted working functionality.
- Do not invent grant tier limits, financial rules, or scoring values — the product owner decides. On ambiguity: preserve the documented requirement, add a TODO, explain what's missing, ask before assuming.
- Recommended dev order (shell+onboarding → explore/detail → donation → transparency/trace → login/impact → proposals → learn/profile → Release 2) does **not** override the weekly assignment.

## 3. Release gating

**Release 1 pages:** P00 App Shell, P01 Onboarding, P02 Auth, P03 Explore, P04 Project Detail, P05 Org Profile, P06 Donation, P07 Transparency, P08 Trace/E-Receipt, P09 My Impact, P11 Submit Proposal, P12 My Proposals, P13 Notifications, P16 Learn, P17 Profile/Settings.

**Release 2 — never build before explicitly requested:** P10 Corporate Grants, P14 Grant Hub, P15 Proposal Detail, public voting, finalists, selection statistics, expert review details, the Hibah bottom-nav tab.

**Explicitly excluded — never build, never replace with invented features:** intermediary org selection dashboard (separate web app, not here), volunteer training, volunteer certificates, forum, comments, volunteer badges.

Routes: P00 ShellRoute; `/onboarding`, `/auth`, `/explore` (`?view=map`), `/project/:id` (`?tab=reports`), `/org/:id`, `/donate/:projectId`, `/donate/status/:donationId`, `/donate/platform`, `/transparency`, `/transparency/trace/:donationId`, `/impact`, `/grants/corporate`, `/grants/apply`, `/grants/my-proposals` (+ `/:id`), `/grants` (+ `/:id`, `?tab=vote|finalists|stats`), `/proposal/:id` (`?tab=expert`), `/learn`, `/profile`, `/settings`.

## 4. Product invariants (easy to get wrong)

- **Fund A (program donations): 100% to projects. Fund B (operational donations/sponsors): platform costs. Never mix.** All fixed financial values live in one config file — never hardcoded in widgets.
- Transparency, donation trace (public part), and Learn need **no login**. Ask for login only when a protected action requires it, via prompt card/screen, then return the user to the original page **and step**.
- Never show "ditolak" in user-facing UI. Failed selection = "Belum lolos seleksi siklus ini".
- Grant selection: weighted expert assessment with publicly disclosed **and locked** weights; public vote is one component only; voting never paid or rewarded.
- Sponsors/vendors must not control content, project priorities, or conservation decisions.
- Bottom nav: exactly 4 tabs in Release 1 (Jelajahi, Transparansi, Dampakku, Profil); 5 with Hibah in Release 2 — controlled by **one release config flag**, not duplicated per widget. Tabs preserve scroll position and history (`StatefulShellRoute` or equivalent). Every non-primary page has a back button. P11/P12/P13/P16 reachable via Profile in Release 1; bell icons on Explore and My Impact open P13. My Impact shows a login prompt when logged out instead of blocking silently.
- Saved projects and reports must work offline; show an offline banner in the shell.
- Mock OTP is `123456`; max 3 attempts before resend; 60s countdown; token stored with `flutter_secure_storage`.
- Onboarding: 5 interests (original concept: Penyu, Karang, Mangrove, Mamalia laut, Lamun), at least one required ("Pilih minimal satu"), saved via `shared_preferences` (`onboarding_done = true`), used to sort Explore. **Current drift:** `AppConfig.interestIds` uses the revised set `sampah_laut`, `terumbu_karang`, `mangrove`, `perikanan`, `satwa_laut` (Sampah Laut, Terumbu Karang, Mangrove, Perikanan Berkelanjutan, Satwa Laut), but `assets/mock/projects.json` still tags the old categories, so "Untuk minatmu" only matches `mangrove` for now. `TODO(P01-part-4)` — keep the documented concept until the mock data revision and product-owner confirmation land.
- P11 grant tiers come from `assets/mock/grant_tiers.json`.

## 5. Code conventions

- Feature-oriented structure under `lib/` (`app/`, `core/{config,constants,router,theme,localization,utils}`, `shared/widgets`, `features/<name>/{data,domain,presentation}`). This is guidance — **inspect the repo first and preserve the architecture that actually exists.**
- Reusable widgets live once in `shared/widgets` — never copied into feature folders.
- Every applicable screen handles: loading, empty, error, offline, login-required — via shared state widgets.
- No hardcoded user-facing strings: all UI text supports Indonesian + English; numbers/dates follow active locale.
- UI: Material 3, ocean blue/teal/coral, Plus Jakarta Sans, 16dp base padding, 16dp card radius.
- **Mock data only — no backend.** Data comes from repository interfaces with mock implementations (JSON under `assets/mock/`) so a real API can later replace mocks without UI rewrites. Never change framework or add a backend without permission.
- Dependencies allowed where appropriate: `go_router`/`StatefulShellRoute`, `shared_preferences`, `flutter_secure_storage`, `flutter_form_builder`, `Hive` (saved projects). No unnecessary dependencies.

## 6. Repository state (verified 2026-11-29)

- Implemented Flutter app, not a starter: feature-oriented `lib/` tree, `assets/mock/` JSON + report photos, 60 `*_test.dart` files + 7 test helpers, Android + web targets. Git remotes: `origin` = `echoo21/bluetrackproject`, `upstream` = `MANUSIAdosa/bluetrackproject`.
- Flutter 3.47.6 stable / Dart 3.13.5 (`pubspec.yaml` still declares `sdk: ^3.13.4`); `flutter_lints ^6.0.0`; `analysis_options.yaml` excludes `build/`, `android/`, `web/`. `flutter analyze` is clean (2026-11-29).
- Installed: `go_router`, `flutter_riverpod`, `shared_preferences`, `flutter_secure_storage`, `hive`/`hive_flutter`, `flutter_map`, `latlong2`, `geolocator`, `connectivity_plus`, `http`, `fl_chart`, `lottie`, `video_player`, `cached_network_image`, `image_picker`, `flutter_form_builder`, `pdf`/`printing`, `intl`, `flutter_localizations`.
- Assets: `assets/mock/` (JSON + 4 report photos), `assets/images/interests/`, `assets/icons/categories/`, Plus Jakarta Sans under `assets/fonts/`; all declared in `pubspec.yaml`. There is **no** `assets/mock/grant_tiers.json` yet (P11 not implemented).
- App default locale is **English** (`Locale('en')` in `lib/app/app.dart`); ID copy remains in `AppLocalizations` and the mock JSON, but Settings has no runtime language switch.
- Implemented beyond the SP01 table: P13 notifications, P16 Learn + saved articles, P08 trace/E-Receipt, the Aksi family (actions, detail, report wizard with map pin/geocoding/photos/review/simulation, My Reports, My Actions, community-action apply), legal pages, Explore map clustering/filtering, offline snapshots. P10/P11/P12/P14/P15 and the Hibah tab remain unimplemented.
- `flutter test` (2026-11-29): the full run did **not** finish — it hung at `explore_page_test.dart` ("the saved scope count follows the saved collection") and was stopped at **489 passed / 28 failed**. Observed failures are concentrated in stale scratch `_tmp_explore_*` visual/scale probes + P08 goldens and `explore_page_test.dart` category-rail/results-line assertions, plus `my_reports_page_test.dart` small-phone overflow and `org_profile_page_test.dart` member-data fallback. `flutter test test/notifications_test.dart` passes (35/35) — the old "2 known failures in notifications_test.dart" note is obsolete.
- **Route/nav drift vs §§3–4 (needs product-owner confirmation):** the implemented bottom nav is Jelajahi (`/explore`), **Aksi** (`/actions`), Dampakku (`/impact`), Profil (`/profile`); Aksi replaced Transparansi. `transparency_page.dart` exists but `/transparency` is **not** registered; donation trace is `/support/trace/:donationId`, not the spec's `/transparency/trace/:donationId`. Registered extras: `/notifications`, `/profile/interests`, `/legal/privacy`, `/legal/terms`, `/report`, `/report/success/:id`, `/my-reports`, `/my-actions`, `/community-action/apply`, `/actions/:id`. `/donate/platform` is in `Routes.allRoutes` but has no registered `GoRoute`. Release 2 `/grants` routes and the Hibah tab are not registered (`AppConfig.isRelease2 == false`). Aksi-family and shell names are marked provisional with `TODO(P00-part-2)` / `TODO(P00-part-3)`.
- **Gotcha:** adding an asset directory (e.g. `assets/mock/`) requires declaring it under `flutter: assets:` in `pubspec.yaml` + `flutter pub get`, or asset loads fail.

## 7. Mandatory workflow per request

1. **Inspect repo** — current files, `pubspec.yaml`, architecture, routes, components. Do not assume it's empty or that a prior task was completed.
2. **Determine scope** — subproject, week(s), exact tasks, excluded tasks.
3. **Plan** concisely.
4. **Implement** only in scope: reuse existing components, no unrelated rewrites, no future features, no backend, no undocumented functionality.
5. **Verify** — run `flutter pub get` after dependency changes, then `flutter analyze`, `flutter test`. Report actual results honestly; never claim a command ran when it didn't.
6. **Report** — requested scope, tasks completed, files created/modified, verification results, known issues, remaining tasks, next unfinished week.

### Task statuses

`IDLE` · `IN PROGRESS` · `DONE` · `BLOCKED`. Code generated ≠ DONE; verify first. Never mark future tasks complete. If the Excel logbook isn't in the repo, report status in your response instead of pretending to update it.

## 8. Weekly assignments — Subproject 01 (deadline 2026-10-07)

Logbook lists all four groups as IDLE until repo inspection proves otherwise. Task groups are independent — do not implement another group's tasks.

**Week 01 — Foundation**
- G1 · P00/P01 (Trevan Edgard): Material 3 theme — colors (ocean blue, teal, coral), Plus Jakarta Sans, 16dp padding, 16dp card radius.
- G2 · P02 (Anthony Louis): login form layout — email field, phone +`62` prefix, Continue, Send Code, privacy policy text, continue-without-login link.
- G3 · P03 (Richie Hujaya): shared widgets — PrimaryButton, StepIndicator, VerifiedBadge, FilterChipRow, ProgressBar, Skeleton, EmptyState, ErrorState.
- G4 · P04/P05 (Vincent Oswaldo Tio): mock project + org data; P04 header (image gallery, dot indicator, category chip, title, org row, VerifiedBadge).

**Week 02 — Main components**
- G1 · P00: BottomNavigationBar 4 tabs (icons, labels, notification badge), App Shell, offline banner.
- G2 · P02: six OTP boxes, resend countdown, validation error, button loading state.
- G3 · P03: ProjectCard, ProgressRing, Explore app bar, search field, category FilterChipRow, list/map toggle, project list.
- G4 · P04: funding card (progress, raised, target), TabBar (Tentang/Anggaran/Laporan/Ulasan), About tab, sticky Donate button.

**Week 03 — Completion**
- G1 · P01: ocean fact slides (~55% illustration area), dot indicator, Skip, Next → Choose Interests, interest grid (5 interests), Start button.
- G2 · P02/P06: shared login prompt card; P06 StepIndicator, quick amount chips, custom amount field, one-time/monthly toggle, Continue.
- G3 · P03: horizontal "Untuk minatmu" section, Tersimpan chip, loading/empty/error states.
- G4 · P04/P05: P04 Budget tab table; P05 org header, numeric summary card, verification checklist, download audit, contact buttons.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
