import 'dart:async';
import 'dart:io';

import 'package:blue_track/core/config/app_config.dart';
import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/core/state/preferences_state.dart';
import 'package:blue_track/features/settings/presentation/delete_account_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_harness.dart';

/// Settings → Delete account, with stub Explore and Settings destinations.
GoRouter _router(DeleteAccountPage page) => GoRouter(
  initialLocation: Routes.settings,
  routes: [
    GoRoute(
      path: Routes.settings,
      builder: (_, _) => const Scaffold(body: Text('stub-settings')),
    ),
    GoRoute(path: Routes.deleteAccount, builder: (_, _) => page),
    GoRoute(
      path: Routes.explore,
      builder: (_, _) => const Scaffold(body: Text('stub-explore')),
    ),
  ],
);

Future<GoRouter> _open(WidgetTester tester, DeleteAccountPage page) async {
  final router = _router(page);
  await tester.pumpWidget(wrapRouter(router));
  await tester.pumpAndSettle();
  router.push(Routes.deleteAccount);
  await tester.pumpAndSettle();
  return router;
}

FilledButton _confirm(WidgetTester tester) => tester.widget<FilledButton>(
  find.byKey(const ValueKey('delete-account-confirm')),
);

Future<void> _tick(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('delete-account-understand')));
  await tester.pumpAndSettle();
}

Future<void> _pressDelete(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('delete-account-confirm'));
  await tester.ensureVisible(button);
  await tester.tap(button);
}

void main() {
  setUp(() => AuthController.instance.setSignedIn(true));
  tearDown(() => AuthController.instance.setSignedIn(false));

  testWidgets('explains what is lost; delete stays off until ticked', (
    tester,
  ) async {
    await _open(tester, const DeleteAccountPage());

    expect(find.text('Hapus akun?'), findsOneWidget);
    expect(find.text('Profil dan data masuk akunmu'), findsOneWidget);
    expect(_confirm(tester).onPressed, isNull);

    await _tick(tester);
    expect(_confirm(tester).onPressed, isNotNull);
  });

  testWidgets('cancel goes back without deleting', (tester) async {
    var calls = 0;
    await _open(tester, DeleteAccountPage(onDelete: () async => calls++));

    await _tick(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('delete-account-cancel')),
    );
    await tester.tap(find.byKey(const ValueKey('delete-account-cancel')));
    await tester.pumpAndSettle();

    expect(find.text('stub-settings'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('deleting shows progress, then lands on Explore with a note', (
    tester,
  ) async {
    final gate = Completer<void>();
    final router = await _open(
      tester,
      DeleteAccountPage(onDelete: () => gate.future),
    );

    await _tick(tester);
    await _pressDelete(tester);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_confirm(tester).onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.text('stub-explore'), findsOneWidget);
    expect(find.text('Akunmu sudah dihapus.'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets('a failure keeps the page and says so', (tester) async {
    await _open(
      tester,
      DeleteAccountPage(onDelete: () async => throw StateError('offline')),
    );

    await _tick(tester);
    await _pressDelete(tester);
    await tester.pumpAndSettle();

    expect(find.text('Akun gagal dihapus. Coba lagi.'), findsOneWidget);
    expect(find.byType(DeleteAccountPage), findsOneWidget);
    expect(_confirm(tester).onPressed, isNotNull);
  });

  testWidgets('fits a 360dp phone at 200% text and a wide window', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, const DeleteAccountPage());

    expect(tester.takeException(), isNull);
    // Every control is reachable by scrolling, down to Cancel.
    for (final key in const [
      'delete-account-understand',
      'delete-account-confirm',
      'delete-account-cancel',
    ]) {
      await tester.scrollUntilVisible(find.byKey(ValueKey(key)), 120);
    }
    expect(tester.takeException(), isNull);

    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    final width = tester
        .getSize(find.byKey(const ValueKey('delete-account-confirm')))
        .width;
    expect(width, lessThanOrEqualTo(560));
  });

  testWidgets('guests are sent back to Settings', (tester) async {
    AuthController.instance.setSignedIn(false);
    await _open(tester, const DeleteAccountPage());

    expect(find.text('stub-settings'), findsOneWidget);
    expect(find.byType(DeleteAccountPage), findsNothing);
  });

  group('mock deletion', () {
    const secureStorage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    late Directory hiveDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        AppConfig.interestsKey: ['coral'],
        AppConfig.notificationProjectUpdatesKey: false,
        'action_registered.a07': true,
      });
      OnboardingState.interests.value = const ['coral'];
      NotificationPreferencesController.instance.init(projectUpdates: false);
      hiveDir = await Directory.systemTemp.createTemp('bluetrack_delete');
      Hive.init(hiveDir.path);
      await Hive.openBox<dynamic>(AppConfig.savedProjectsBox);
      await SavedProjectsController.instance.load();
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorage, null);
      NotificationPreferencesController.instance.reset();
      OnboardingState.interests.value = const [];
      await Hive.close();
      if (hiveDir.existsSync()) hiveDir.deleteSync(recursive: true);
    });

    test('clears what the device keeps for the account', () async {
      await SavedProjectsController.instance.toggle('p01');

      await clearLocalAccountData();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(AppConfig.interestsKey), isEmpty);
      expect(OnboardingState.interests.value, isEmpty);
      expect(prefs.containsKey(AppConfig.notificationProjectUpdatesKey), false);
      expect(NotificationPreferencesController.instance.projectUpdates, isTrue);
      expect(prefs.containsKey('action_registered.a07'), isFalse);
      expect(SavedProjectsController.instance.ids, isEmpty);
      expect(Hive.box<dynamic>(AppConfig.savedProjectsBox).isEmpty, isTrue);
    });

    testWidgets('a failed sign-out keeps the interests and the session', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorage, (_) async {
            throw PlatformException(code: 'keystore');
          });
      await _open(tester, const DeleteAccountPage());

      await _tick(tester);
      await _pressDelete(tester);
      await tester.pumpAndSettle();

      expect(find.text('Akun gagal dihapus. Coba lagi.'), findsOneWidget);
      expect(AuthController.instance.signedIn, isTrue);
      expect(OnboardingState.interests.value, ['coral']);
      expect(NotificationPreferencesController.instance.projectUpdates, false);
    });
  });
}
