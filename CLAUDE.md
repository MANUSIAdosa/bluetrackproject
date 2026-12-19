# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project rules

BlueTrack is a Flutter app for marine conservation and transparent donations. Read `AGENTS.md` before changing code. It governs product scope, release gates and the inspect → scope → plan → implement → verify → report workflow. Implement only the requested week, subproject or feature. Do not add a backend or enable Release 2 without an explicit request. Communicate in Indonesian unless asked otherwise; keep code identifiers in English.

`AGENTS.md` §6 is a dated snapshot, not the current route table or test baseline. Follow its Graphify instructions before source searches when `graphify-out/graph.json` exists.

## Commands

```bash
flutter pub get                    # setup and after dependency or asset changes
flutter run                        # Android or web
flutter analyze
flutter test                       # full suite
flutter test test/donation_trace_page_test.dart
flutter test test/donation_trace_page_test.dart --plain-name "marks all milestones when the trace is complete"
flutter test test/localization_test.dart
dart format test/donation_trace_page_test.dart  # substitute only the Dart files touched
flutter build apk
flutter build web
```

Register each new asset directory under `flutter: assets:` in `pubspec.yaml` before running `flutter pub get`.

## Startup and navigation

`lib/main.dart` starts auth initialization, opens Hive for saved projects and restores onboarding, locale and notification preferences from `shared_preferences`. It runs `ProviderScope(child: BlueTrackApp(...))` before starting `OfflineController` asynchronously. The shell listens for connectivity changes to display the offline banner.

`lib/app/app.dart` creates the router once and rebuilds `MaterialApp.router` on locale changes. `createRouter` in `lib/core/router/app_router.dart` seeds `OnboardingController` so the redirect can read onboarding state synchronously without accessing storage.

- `StatefulShellRoute.indexedStack` preserves separate histories and scroll positions for Jelajahi, Aksi, Dampakku and Profil. Detail pages use the root navigator above the shell. `TabConfig` and the release flag live in `lib/core/config/app_config.dart`.
- Transparency is a public page, not a tab: Profil → `/transparency` → `/donate/platform`. Keep the literal platform route before `/donate/:projectId` so `platform` is not parsed as a project ID. Public donation trace uses `/support/trace/:donationId`. Confirm with the product owner before changing navigation to match older specs.
- Define paths and URL builders in `lib/core/router/routes.dart` and register matching `GoRoute`s in `app_router.dart`. Notification targets also depend on `Routes.isKnown()` checking `Routes.allRoutes`.

## State and data flow

- Most features listen to singleton `ChangeNotifier` controllers in `lib/core/state/app_state.dart` and `preferences_state.dart`. Controllers own persistence: secure storage for mock auth tokens, preferences for onboarding and settings, Hive for saved project IDs and separate offline snapshots.
- Notifications use Riverpod instead. In `lib/features/notification/application/notification_providers.dart`, the list notifier reloads the repository after mutations and the unread badge derives from that list. Override `notificationRepositoryProvider` inside `ProviderScope` for tests.
- Feature pages consume repositories backed by `assets/mock/` JSON. Check `lib/features/repositories.dart` for shared instances and feature `data/` folders for local stores. `DonationMemoryStore` makes new P06 donations available to P08 trace even though they are absent from JSON. `MyReportsStore` supplies session reports; detail deep links can resolve an ID via `ReportRepository.getReportById`.
- Keep Fund A (100% to projects) separate from Fund B (platform operations). Fixed amounts, OTP rules, storage keys and simulation settings belong in `AppConfig`, not widgets. Transparency, public trace and Learn require no login; protected actions return users to the original step after authentication.

## UI and localization

Use the Material 3 theme and `AppColors`/`AppDimens` in `lib/core/theme/`. Reuse `lib/shared/widgets/` for cross-feature UI and loading, empty, error, offline and login states. Keep feature-only widgets in that feature's `presentation/widgets/`.

`LocaleController` defaults to Indonesian. Use `context.tr(...)` with both `id` and `en` entries in `lib/core/localization/app_localizations.dart`, not ARB files. `test/localization_test.dart` checks key parity, nonempty values and matching placeholders. Use `Formatters` in `lib/core/utils/formatters.dart` for localized amounts, numbers and dates.

## Testing

- `test/support/test_harness.dart` provides `wrapPage`, `wrapRouter`, phone sizing and fakes. Both wrappers default to Indonesian. Use fake repositories in widget tests rather than asset IO in fake-async frames; test asset parsing separately. Initialize Hive in a temporary directory for storage tests (see `test/routes_test.dart`).
- Explore animations can keep `pumpAndSettle` waiting indefinitely. Use bounded `pump(Duration(...))` calls for shell tests. Report targeted results separately from full-suite results.
- `test/_tmp_explore_*_test.dart` contains scratch visual probes. Do not regenerate unrelated baselines. For intentional P08 updates, run `flutter test --update-goldens test/_p08_visual_check_test.dart` and inspect the PNGs in `test/goldens/`; failure diffs appear in `test/failures/`.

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
