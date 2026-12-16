# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project rules

`AGENTS.md` is the authoritative product, scope, and workflow spec: implement only the week/subproject explicitly requested, respect Release 1/2 gating, and follow the inspect → scope → plan → implement → verify → report cycle. Read it before changing code. This file only covers commands and architecture.

## Commands

```bash
flutter pub get                    # after any dependency or asset change
flutter analyze                    # must be clean
flutter test                       # full suite
flutter test test/donation_trace_page_test.dart
flutter test test/donation_trace_page_test.dart --plain-name "opens the project reports tab"
flutter test test/my_reports_page_test.dart
flutter test --update-goldens test/_p08_visual_check_test.dart
flutter run                        # targets currently configured: Android, web
flutter build apk
flutter build web
dart format lib test
```

Asset directories must be registered under `flutter: assets:` in `pubspec.yaml`; when adding a new directory, run `flutter pub get` afterwards or asset loads fail.

`dart format lib test` reformats the whole tree and can create unrelated diffs; format only the paths you touched when scope matters.

## Architecture

### Bootstrap

- `lib/main.dart` initializes Hive (box `saved_projects`), loads `SavedProjectsController`, reads the onboarding flag, stored locale (`AppConfig.localeKey`), and notification preferences (`AppConfig.notification*Key`) from `shared_preferences` into `LocaleController` and `NotificationPreferencesController`, initializes `AuthController`, starts `OfflineController` (real connectivity via `connectivity_plus`), then runs `ProviderScope(child: BlueTrackApp(...))`.
- `lib/app/app.dart` builds `MaterialApp.router` with `buildAppTheme()`, `AppLocalizations`, and `createRouter(onboardingDone:)`. It binds `locale: LocaleController.instance.locale` (defaulting to `Locale('id')`) and rebuilds when `LocaleController` changes. `AGENTS.md` still says English — trust the code here.
- `lib/core/config/app_config.dart` is the single source for fixed values: Release 2 flag, storage keys, revised onboarding interest ids, mock OTP rules, donation amounts/presets, mock page size, report-wizard map centre and simulated submission values, and `TabConfig` (bottom-nav tab list and count). Never duplicate these values inside widgets.

### Routing and navigation

- `lib/core/router/routes.dart` owns path constants, URL builders (`Routes.projectDetailUrl(id)`, `Routes.donationTraceUrl(id)`, …), and `allRoutes`. `Routes.isKnown()` validates notification targets against `allRoutes`, so register every new route there and navigate through the builders instead of hardcoding strings.
- `lib/core/router/app_router.dart` is the only router. Detail routes use `parentNavigatorKey: rootKey` so they push above the shell and show a back button. The four tabs live inside one `StatefulShellRoute.indexedStack`, preserving each tab's history and scroll position: `/explore`, `/actions`, `/impact`, `/profile`.
- Registered detail/root routes: `/onboarding`, `/profile/interests` (edit interests), `/auth` (`?redirect=`), `/monitoring`, `/notifications`, `/learn`, `/settings`, `/legal/privacy`, `/legal/terms`, `/project/:id` (`?tab=`), `/org/:id`, `/donate/:projectId`, `/donate/status/:donationId`, `/support/trace/:donationId`, `/actions/:id`, `/actions/:id/register`, `/report` (`?resume=1`), `/report/success/:id`, `/my-reports`, `/my-reports/:reportId`, `/my-actions`, `/community-action/apply`. `Routes.allRoutes` also lists `/donate/platform`, but no `GoRoute` is registered for it yet — `Routes.isKnown()` accepts it while navigation to it would fall through.
- The onboarding redirect is synchronous and reads `OnboardingController`, seeded by `createRouter(onboardingDone:)`; it never writes preferences itself.
- Page variants are driven by query parameters: `?tab=` (project detail tabs), `?view=map`, `?redirect=`, `?resume=`, etc.
- Code reality vs. `AGENTS.md`: the shell's second tab is **Aksi** (`/actions`), which replaced the former Transparansi tab. `transparency_page.dart` still exists but is not routed. Donation trace is `/support/trace/:donationId`, not the spec's `/transparency/trace/:donationId`. The Aksi-family paths are marked `TODO(P00-part-3)` as proposals pending team agreement. Treat `AGENTS.md` as the product source and confirm with the product owner before rewiring navigation.

### State management (hybrid by design)

- Riverpod (`flutter_riverpod`) is used for P13 notifications only: `notificationRepositoryProvider`, `notificationListProvider` (an `AsyncNotifier` that re-reads the repository after every mutation), and `unreadCountProvider` (derived badge count). Any widget watching these must sit under a `ProviderScope`; tests override the repository provider with a fake.
- Everything else uses singleton `ChangeNotifier` controllers from `lib/core/state/app_state.dart` (`AuthController`, `OnboardingController`, `SavedProjectsController`, `OfflineController`) and `lib/core/state/preferences_state.dart` (`LocaleController`, `NotificationPreferencesController`) with `ListenableBuilder`/`AnimatedBuilder`. `OnboardingState` and the preference controllers own `shared_preferences` writes. `OfflineController` subscribes to `connectivity_plus` via `lib/core/state/connectivity_service.dart`.
- Persistence split: `shared_preferences` for onboarding flag/interests, locale, and notification preferences, `flutter_secure_storage` for the mock auth token, Hive box `saved_projects` for saved ids, Hive box `saved_project_snapshots` (opened lazily by `SavedProjectStore`) for offline project payloads, plus in-memory/Hive-backed stores for report drafts (`ReportDraftStore`), my reports (`MyReportsStore`) and saved learn articles (`SavedArticleStore`).

### Data layer

- Each feature has `data/` interfaces plus mock implementations that read `assets/mock/*.json` through `rootBundle`. UI depends on the interface so a real API can replace mocks without rewriting pages.
- `lib/features/repositories.dart` is the app-wide registry for projects, filters, organizations, and notifications. Other features use their own repositories directly (for example, `DonationTracePage` accepts an optional repository for tests). Newer features follow the same split: `report_repository.dart`, `review_repository.dart`, `geocoding_service.dart`, `my_reports_store.dart`, `saved_article_store.dart`.
- `DonationMemoryStore` bridges donations created at runtime by the P06 flow into P08, where they do not exist in the JSON assets.
- Report submission (P04 "Lapor" / Aksi family) is a multi-step wizard (`features/report_submit`) with draft persistence, map pin + Nominatim-style address search (`geocoding_service.dart` via `http`), photo picker, review, simulated submission (`AppConfig.reportSubmitDelay` / `reportSubmitSimulateFailure`), and a success page.
- Widget tests must not rely on real asset IO inside fake-async frames; use the fakes in `test/support/test_harness.dart` (also `fake_connectivity_service.dart`, `fake_report_location_service.dart`, `fake_tile_provider.dart`, plus report/review/organization fixtures) or call a repository's `loadFromAsset()` from a plain unit test.

### Localization, theme, formatting

- `lib/core/localization/app_localizations.dart` is a custom map-based ID/EN implementation, not ARB/intl. Access strings with `context.tr('key', {'n': '2'})`; never hardcode user-facing text. Every new key must be added to both `id` and `en` maps — `test/localization_test.dart` enforces key parity, non-empty values, and matching `{placeholders}`. The app ships with Indonesian as the runtime default (`LocaleController.fallbackLocale = Locale('id')`), so tests and screenshots start in Indonesian.
- `lib/core/theme/app_colors.dart` defines `AppColors` and `AppDimens` (16dp padding, 16dp card radius). `app_theme.dart` builds the Material 3 theme (Plus Jakarta Sans, ocean/teal/coral, component themes).
- `Formatters` in `lib/core/utils/formatters.dart` formats currency, dates, numbers, and notification timestamps by active locale. Use it instead of formatting inline.

### UI composition

- Feature folders map to product areas: `explore` (P03), `monitoring` (P01), `project` (P04 detail/reports/reviews), `organization` (P05), `donation` (P06), `support` (P08 trace/E-Receipt), `notification` (P13), `onboarding`, `auth`, `impact`, `learn`, `profile`, `settings`, `shell`, `legal`, plus the Aksi family (`actions`, `report`, `report_submit`, `my_reports`, `my_actions`, `community_action`). `transparency` exists but is currently unrouted.
- `lib/shared/widgets/` holds reusable widgets used across features (`PrimaryButton`, `ProjectCard`, `ProgressRing`, `FilterChipRow`, `ProgressBar`, `StepIndicator`, `VerifiedBadge`, `CategoryIcon`, `EmptyState`, `ErrorState`, `Skeleton`, `OfflineBanner`, `LoginPromptCard`, `NotificationBell`, `DonationTimeline`, …). Reuse them; never copy a widget into a feature folder.
- Pages live under `lib/features/<feature>/presentation/`, with feature-only widgets in `presentation/widgets/`.
- Pages handle loading, empty, error, offline, and login-required states through the shared widgets.
- My Reports is a routed surface: the list (`my_reports_page.dart`) uses the image-left card in `widgets/my_report_card.dart` and a horizontal `ChoiceChip` status rail; tapping a card pushes `/my-reports/:reportId` (`my_report_detail_page.dart`), not a bottom sheet. `MyReportsStore` is the session source; deep links resolve one report through `ReportRepository.getReportById`. The old detail sheet and status filter sheet no longer exist.

### Testing

- `test/support/test_harness.dart` provides `wrapPage` (theme + localization + `ProviderScope` with a fake notification repository), `wrapRouter`, `phoneSized`, `buildProject`, and in-memory fake repositories. Prefer these over asset-backed mocks in widget tests.
- Widget tests assert rendered Indonesian/English copy and stable `ValueKey` names (for example `p08-view-reports`). Visual checks/goldens live in `test/goldens/`; regenerate intentionally after visual changes with `--update-goldens` and review the PNG. Failure diffs land in `test/failures/`.
- `test/_tmp_explore_*_test.dart` are committed scratch visual/scale probes (goldens + small-phone overflow checks), not feature acceptance tests. Their failures are currently out of sync with the Explore UI — don't treat them as regressions in a feature change, and don't regenerate them casually.
- Tests that touch Hive must initialize it against a temp directory first (see `test/routes_test.dart`). The app shell cannot always `pumpAndSettle` because Explore contains non-settling animation; fixed `pump(Duration)` calls are used there.
- Known test state (2026-12-05): My Reports + localization pass (25/25). `test/p04_reports_tab_test.dart` test "period chips refilter the metrics, chart and list" fails at HEAD (confirmed in a clean worktree) and is unrelated. The full suite still hangs/has stale goldens per `AGENTS.md` §6 (2026-11-29) — run targeted suites and don't claim the suite is green.

## Token Efficiency Rules

- Prefer minimal context usage and concise responses.
- Do not use brainstorming for simple tasks.
- Do not create extensive planning documents for small changes.
- Avoid subagents unless explicitly necessary.
- Prefer sequential execution over parallel agents.
- Use existing dependencies and project architecture.
- Avoid unnecessary code refactoring.
- Run only relevant tests.
- Do not repeat file analysis unless necessary.
- Explain completed changes briefly.
- Prioritize correctness over unnecessary abstractions.
