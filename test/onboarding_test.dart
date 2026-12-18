import 'package:blue_track/core/config/app_config.dart';
import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/onboarding/presentation/onboarding_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_harness.dart';

const introTitle = 'Jaga laut, mulai dari pesisir terdekatmu';
const signInTitle = 'Masuk agar laporan dan dukunganmu tersimpan';

Future<void> pumpOnboarding(WidgetTester tester, {Locale? locale}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    locale == null
        ? wrapPage(const OnboardingPage())
        : wrapPage(const OnboardingPage(), locale: locale),
  );
  await tester.pumpAndSettle();
}

Future<void> tapContinue(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
  await tester.pumpAndSettle();
}

Future<void> tapInterest(WidgetTester tester, String id) async {
  await tester.ensureVisible(find.byKey(ValueKey('interest.option.$id')));
  await tester.pump(); // lay out the scroll before tapping
  await tester.tap(find.byKey(ValueKey('interest.option.$id')));
  await tester.pumpAndSettle();
}

bool isChecked(WidgetTester tester, String id) => tester
    .widget<CheckboxListTile>(find.byKey(ValueKey('interest.option.$id')))
    .value!;

/// A router with stub Explore and Auth destinations, starting at onboarding.
GoRouter stubRouter() => GoRouter(
  initialLocation: Routes.onboarding,
  routes: [
    GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingPage()),
    GoRoute(path: Routes.explore, builder: (_, _) => const Text('Explore')),
    GoRoute(path: Routes.auth, builder: (_, _) => const Text('Auth')),
  ],
);

void main() {
  setUp(() {
    OnboardingState.interests.value = [];
    AuthController.instance.setSignedIn(false);
  });
  tearDown(() => AuthController.instance.setSignedIn(false));

  group('screen 1: intro and interests', () {
    testWidgets('shows the intro and five interests with their photos', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      expect(find.text(introTitle), findsOneWidget);
      const photos = {
        'sampah_laut': 'marine_waste.jpg',
        'terumbu_karang': 'coral_reef.jpg',
        'mangrove': 'mangrove.jpg',
        'perikanan': 'sustainable_fishery.jpg',
        'satwa_laut': 'marine_wildlife.jpg',
      };
      for (final entry in photos.entries) {
        final image = tester.widget<Image>(
          find.byKey(ValueKey('interest.image.${entry.key}')),
        );
        expect(
          (image.image as AssetImage).assetName,
          'assets/images/interests/${entry.value}',
        );
      }
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('interests are optional: Continue works with none picked', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Lanjut'),
      );
      expect(button.onPressed, isNotNull);

      await tapContinue(tester);
      expect(find.text(signInTitle), findsOneWidget);
    });

    testWidgets('tapping a row toggles it, several can be picked', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      await tapInterest(tester, 'sampah_laut');
      await tapInterest(tester, 'satwa_laut');
      expect(isChecked(tester, 'sampah_laut'), isTrue);
      expect(isChecked(tester, 'satwa_laut'), isTrue);
      expect(isChecked(tester, 'mangrove'), isFalse);

      await tapInterest(tester, 'sampah_laut');
      expect(isChecked(tester, 'sampah_laut'), isFalse);
    });

    testWidgets('the info sheet lists all five interests and closes', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      await tester.tap(find.byKey(const ValueKey('p01.interests.infoButton')));
      await tester.pumpAndSettle();

      expect(find.text('Tentang Minat'), findsOneWidget);
      for (final id in AppConfig.interestIds) {
        expect(find.byKey(ValueKey('interestInfo.row.$id')), findsOneWidget);
      }
      expect(
        find.text(
          'Belum ada proyek sampah laut di Jelajahi, jadi minat ini belum '
          'mengubah urutan proyek.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('interestInfo.row.mangrove')),
        findsNothing,
      );
    });

    testWidgets('English copy is used for the English locale', (tester) async {
      await pumpOnboarding(tester, locale: const Locale('en'));

      expect(
        find.text('Look after the sea, starting from your coast'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in or sign up'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
    });
  });

  group('screen 2: sign in or guest', () {
    testWidgets('sign-in is the one primary action, guest the secondary', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      await tapContinue(tester);

      expect(find.byType(FilledButton), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Masuk atau daftar'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextButton, 'Lanjut sebagai tamu'),
        findsOneWidget,
      );
    });

    testWidgets('the back arrow returns to screen 1 with picks kept', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      await tapInterest(tester, 'mangrove');
      await tapContinue(tester);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text(introTitle), findsOneWidget);
      expect(isChecked(tester, 'mangrove'), isTrue);
    });

    testWidgets('system back returns to screen 1', (tester) async {
      await pumpOnboarding(tester);
      await tapContinue(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(introTitle), findsOneWidget);
    });

    testWidgets('reaching screen 2 does not complete onboarding', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      await tapContinue(tester);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppConfig.onboardingDoneKey), isNull);
    });
  });

  group('finishing', () {
    testWidgets('guest lands on Explore, saved, and cannot come back', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final router = stubRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();

      await tapInterest(tester, 'sampah_laut');
      await tapInterest(tester, 'satwa_laut');
      await tapContinue(tester);
      await tester.tap(find.text('Lanjut sebagai tamu'));
      await tester.pumpAndSettle();

      expect(find.text('Explore'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Explore'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppConfig.onboardingDoneKey), isTrue);
      expect(
        prefs.getStringList(AppConfig.interestsKey),
        containsAll(['sampah_laut', 'satwa_laut']),
      );
      expect(OnboardingController.instance.done, isTrue);
    });

    testWidgets('sign in opens /auth with onboarding already complete', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final router = stubRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();

      await tapContinue(tester);
      await tester.tap(find.text('Masuk atau daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Auth'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppConfig.onboardingDoneKey), isTrue);
      expect(prefs.getStringList(AppConfig.interestsKey), isEmpty);
    });

    testWidgets('a signed-in user skips the sign-in screen', (tester) async {
      AuthController.instance.setSignedIn(true);
      SharedPreferences.setMockInitialValues({});
      final router = stubRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();

      await tapContinue(tester);

      expect(find.text('Explore'), findsOneWidget);
      expect(find.text(signInTitle), findsNothing);
    });
  });

  group('small screens', () {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('320x640 at text scale $scale does not overflow', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpOnboarding(tester);
        expect(tester.takeException(), isNull);

        await tapContinue(tester);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Lanjut sebagai tamu'));
        expect(find.text('Lanjut sebagai tamu'), findsOneWidget);
      });
    }
  });
}
