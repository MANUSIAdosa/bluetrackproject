import 'dart:io';

import 'package:blue_track/core/config/app_config.dart';
import 'package:blue_track/core/router/app_router.dart';
import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/onboarding/presentation/onboarding_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_harness.dart';

void main() {
  late Directory hiveDir;
  setUpAll(() async {
    hiveDir = await Directory.systemTemp.createTemp('interest_preferences');
    Hive.init(hiveDir.path);
    await Hive.openBox<dynamic>(AppConfig.savedProjectsBox);
  });
  tearDownAll(() async {
    await Hive.close();
    await hiveDir.delete(recursive: true);
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OnboardingState.interests.value = [];
  });

  int checkedCount(WidgetTester tester) => tester
      .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
      .where((tile) => tile.value!)
      .length;

  testWidgets('guest completes onboarding and stays complete after reopening', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: Routes.onboarding,
      routes: [
        GoRoute(
          path: Routes.onboarding,
          builder: (_, _) => const OnboardingPage(),
        ),
        GoRoute(
          path: Routes.explore,
          builder: (_, _) => const Text('Explore destination'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut sebagai tamu'));
    await tester.pumpAndSettle();
    expect(find.text('Explore destination'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AppConfig.onboardingDoneKey), isTrue);
    expect(prefs.getStringList(AppConfig.interestsKey), isEmpty);
    expect(OnboardingController.instance.done, isTrue);
    final restarted = createRouter(
      onboardingDone: prefs.getBool(AppConfig.onboardingDoneKey)!,
    );
    addTearDown(restarted.dispose);
    await tester.pumpWidget(wrapRouter(restarted));
    await tester.pump(const Duration(milliseconds: 400));
    expect(restarted.routeInformationProvider.value.uri.path, Routes.explore);
    expect(find.byType(OnboardingPage), findsNothing);
  });

  testWidgets(
    'Settings opens saved interests; save, reopen, cancel and clear work',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        AppConfig.onboardingDoneKey: true,
        AppConfig.interestsKey: ['mangrove'],
      });
      final router = createRouter(onboardingDone: true)..go(Routes.settings);
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-interests')));
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(tester.element(find.byType(OnboardingPage))).uri.path,
        Routes.interests,
      );
      expect(find.text('Lanjut sebagai tamu'), findsNothing);
      expect(checkedCount(tester), 1);
      await tester.tap(
        find.byKey(const ValueKey('interest.option.terumbu_karang')),
      );
      await tester.tap(find.text('Simpan minat'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, Routes.settings);
      expect(
        await OnboardingState.readInterests(),
        containsAll(['mangrove', 'terumbu_karang']),
      );
      expect(
        OnboardingState.interests.value,
        containsAll(['mangrove', 'terumbu_karang']),
      );

      await tester.tap(find.byKey(const ValueKey('settings-interests')));
      await tester.pumpAndSettle();
      expect(checkedCount(tester), 2);
      await tester.tap(
        find.byKey(const ValueKey('interest.option.sampah_laut')),
      );
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(
        await OnboardingState.readInterests(),
        isNot(contains('sampah_laut')),
      );

      await tester.tap(find.byKey(const ValueKey('settings-interests')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('interest.option.mangrove')));
      await tester.tap(
        find.byKey(const ValueKey('interest.option.terumbu_karang')),
      );
      await tester.tap(find.text('Simpan minat'));
      await tester.pumpAndSettle();
      expect(await OnboardingState.readInterests(), isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          AppConfig.onboardingDoneKey,
        ),
        isTrue,
      );
    },
  );

  testWidgets('bundled interest photos load on the Profile picker', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapPage(const OnboardingPage(editInterests: true)),
    );
    await tester.pumpAndSettle();
    for (final id in AppConfig.interestIds) {
      final image = tester.widget<Image>(
        find.byKey(ValueKey('interest.image.$id')),
      );
      final path = (image.image as AssetImage).assetName;
      final bytes = await tester.runAsync(() => rootBundle.load(path));
      expect(bytes!.lengthInBytes, greaterThan(0), reason: path);
    }
  });
}
