import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:blue_track/core/config/app_config.dart';
import 'package:blue_track/core/router/page_transitions.dart';
import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/core/state/preferences_state.dart';
import 'package:blue_track/features/auth/presentation/login_page.dart';
import 'package:blue_track/features/legal/presentation/legal_page.dart';
import 'package:blue_track/features/settings/data/app_info_repository.dart';
import 'package:blue_track/features/settings/presentation/settings_page.dart';

import 'support/test_harness.dart';

class _FakeAppInfo implements AppInfoRepository {
  const _FakeAppInfo([this.version = '0.1.0 (1)']);

  final String? version;

  @override
  Future<String?> appVersion() async => version;
}

Future<void> _failingSignOut() async {
  throw StateError('sign-out failed for the test');
}

/// P17 Settings — grouping, slide-up transition, language choice and the three
/// independent notification preferences.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocaleController.instance.init('id');
    NotificationPreferencesController.instance.reset();
    AuthController.instance.setSignedIn(false);
  });

  tearDown(() {
    LocaleController.instance.reset();
    NotificationPreferencesController.instance.reset();
    AuthController.instance.setSignedIn(false);
  });

  GoRouter settingsRouter({
    SettingsPage page = const SettingsPage(appInfoRepository: _FakeAppInfo()),
  }) => GoRouter(
    initialLocation: Routes.profile,
    routes: [
      GoRoute(
        path: Routes.profile,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-profil'))),
      ),
      GoRoute(
        path: Routes.settings,
        pageBuilder: (context, state) =>
            slideUpPage(key: state.pageKey, child: page),
      ),
      GoRoute(
        path: Routes.auth,
        builder: (context, state) =>
            LoginPage(redirect: state.uri.queryParameters['redirect']),
      ),
      GoRoute(
        path: Routes.legalPrivacy,
        builder: (context, state) => const LegalPage(documentKey: 'privacy'),
      ),
      GoRoute(
        path: Routes.legalTerms,
        builder: (context, state) => const LegalPage(documentKey: 'terms'),
      ),
      GoRoute(
        path: Routes.interests,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-interests'))),
      ),
      GoRoute(
        path: Routes.deleteAccount,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-delete-account'))),
      ),
    ],
  );

  Future<GoRouter> openSettings(
    WidgetTester tester, {
    Locale? locale,
    SettingsPage page = const SettingsPage(appInfoRepository: _FakeAppInfo()),
  }) async {
    final router = settingsRouter(page: page);
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: LocaleController.instance,
        builder: (context, _) => wrapRouter(
          router,
          locale: locale ?? LocaleController.instance.locale,
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.push(Routes.settings);
    await tester.pump();
    return router;
  }

  double slideDy(WidgetTester tester) {
    final slide = find
        .ancestor(
          of: find.byType(SettingsPage),
          matching: find.byType(SlideTransition),
        )
        .first;
    return tester.widget<SlideTransition>(slide).position.value.dy;
  }

  testWidgets('tiga kelompok tampil berurutan, sesi di bawahnya', (
    tester,
  ) async {
    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Atur preferensi dan akun Anda'), findsOneWidget);

    expect(find.text('Preferensi'), findsOneWidget);
    expect(find.text('Tentang Aplikasi'), findsOneWidget);

    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsNWidgets(2));

    double topOf(String key) => tester.getTopLeft(find.byKey(ValueKey(key))).dy;
    expect(
      topOf('settings-group-preferences'),
      lessThan(topOf('settings-group-notifications')),
    );
    expect(
      topOf('settings-group-notifications'),
      lessThan(topOf('settings-group-about')),
    );
    expect(find.byKey(const ValueKey('settings-interests')), findsOneWidget);
    expect(find.text('Minat'), findsOneWidget);

    expect(
      find.byKey(const ValueKey('settings-language-tile')),
      findsOneWidget,
    );
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Pengingat Aksi'), findsOneWidget);
    expect(find.text('Pembaruan Proyek'), findsOneWidget);
    expect(find.text('Status Laporan'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(3));
    for (final toggle in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(toggle.value, isTrue);
    }

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-delete-account')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      topOf('settings-logout'),
      greaterThan(topOf('settings-group-about')),
    );
    expect(
      topOf('settings-delete-account'),
      greaterThan(topOf('settings-logout')),
    );
    expect(find.byIcon(Icons.logout), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pemilih bahasa menampilkan pilihan dan menandai yang aktif', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-language-tile')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih bahasa'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings-language-option-id')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings-language-option-en')),
      findsOneWidget,
    );
    expect(find.text('English'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('memilih English menerapkan dan menyimpan bahasa', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-language-tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-language-option-en')));
    await tester.pumpAndSettle();

    expect(LocaleController.instance.locale.languageCode, 'en');
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Action reminders'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppConfig.localeKey), 'en');

    LocaleController.instance.reset();
    LocaleController.instance.init(prefs.getString(AppConfig.localeKey));
    expect(LocaleController.instance.locale.languageCode, 'en');
  });

  testWidgets('tiga switch notifikasi independen dan tersimpan', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('settings-notif-action-reminders')),
    );
    await tester.pumpAndSettle();

    expect(NotificationPreferencesController.instance.actionReminders, isFalse);
    expect(NotificationPreferencesController.instance.projectUpdates, isTrue);
    expect(NotificationPreferencesController.instance.reportStatus, isTrue);

    await tester.tap(
      find.byKey(const ValueKey('settings-notif-project-updates')),
    );
    await tester.pumpAndSettle();
    expect(NotificationPreferencesController.instance.projectUpdates, isFalse);
    expect(NotificationPreferencesController.instance.reportStatus, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AppConfig.notificationActionRemindersKey), isFalse);
    expect(prefs.getBool(AppConfig.notificationProjectUpdatesKey), isFalse);
    expect(prefs.getBool(AppConfig.notificationReportStatusKey), isNull);

    NotificationPreferencesController.instance.reset();
    NotificationPreferencesController.instance.init(
      actionReminders: prefs.getBool(AppConfig.notificationActionRemindersKey),
      projectUpdates: prefs.getBool(AppConfig.notificationProjectUpdatesKey),
      reportStatus: prefs.getBool(AppConfig.notificationReportStatusKey),
    );
    expect(NotificationPreferencesController.instance.actionReminders, isFalse);
    expect(NotificationPreferencesController.instance.projectUpdates, isFalse);
    expect(NotificationPreferencesController.instance.reportStatus, isTrue);
  });

  testWidgets('switch mempertahankan nilai tersimpan saat halaman dibuka', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.notificationReportStatusKey: false,
    });
    final prefs = await SharedPreferences.getInstance();
    NotificationPreferencesController.instance.init(
      actionReminders: prefs.getBool(AppConfig.notificationActionRemindersKey),
      projectUpdates: prefs.getBool(AppConfig.notificationProjectUpdatesKey),
      reportStatus: prefs.getBool(AppConfig.notificationReportStatusKey),
    );

    await openSettings(tester);
    await tester.pumpAndSettle();

    final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
    expect(switches[0].value, isTrue);
    expect(switches[1].value, isTrue);
    expect(switches[2].value, isFalse);
  });

  testWidgets('keluar berupa tombol outline netral, tanpa kartu merah', (
    tester,
  ) async {
    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    final logout = find.byKey(const ValueKey('settings-logout'));
    await tester.scrollUntilVisible(
      logout,
      200,
      scrollable: find.byType(Scrollable).last,
    );

    expect(tester.widget(logout), isA<OutlinedButton>());
    expect(
      find.ancestor(of: logout, matching: find.byType(Card)),
      findsNothing,
    );
    expect(
      find.descendant(of: logout, matching: find.byIcon(Icons.chevron_right)),
      findsNothing,
    );

    final scheme = Theme.of(tester.element(find.byType(SettingsPage)))
        .colorScheme;
    // Red is kept for the confirmation dialog, never the resting button.
    expect(
      tester.widget<Icon>(find.byIcon(Icons.logout)).color,
      isNot(scheme.error),
    );
    for (final card in tester.widgetList<Card>(find.byType(Card))) {
      expect(card.color, isNull);
    }
  });

  testWidgets('minat dibuka dari kelompok Preferensi', (tester) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-interests')));
    await tester.pumpAndSettle();
    expect(find.text('stub-interests'), findsOneWidget);
  });

  testWidgets('hapus akun hanya tautan kecil menuju halaman terpisah', (
    tester,
  ) async {
    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    final link = find.byKey(const ValueKey('settings-delete-account'));
    await tester.scrollUntilVisible(
      link,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.widget(link), isA<TextButton>());

    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('stub-delete-account'), findsOneWidget);
    // Opening the page alone changes nothing.
    expect(AuthController.instance.signedIn, isTrue);
  });

  testWidgets('halaman meluncur dari bawah dan kembali ke bawah', (
    tester,
  ) async {
    final router = settingsRouter();
    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    router.push(Routes.settings);
    // The router rebuild lands one frame later; the second pump shows the page
    // at the very start of its slide.
    await tester.pump();
    await tester.pump();
    expect(slideDy(tester), 1.0);

    await tester.pump(const Duration(milliseconds: 120));
    expect(slideDy(tester), greaterThan(0));
    expect(slideDy(tester), lessThan(1));

    await tester.pumpAndSettle();
    expect(slideDy(tester), 0.0);

    router.pop();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(slideDy(tester), greaterThan(0));

    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transisi memakai durasi dan kurva yang disepakati', (
    tester,
  ) async {
    expect(settingsSlideDuration, const Duration(milliseconds: 300));
    expect(settingsSlideReverseDuration, const Duration(milliseconds: 250));

    final page = slideUpPage(
      key: const ValueKey('settings-page'),
      child: const SizedBox(),
    );
    expect(page.transitionDuration, settingsSlideDuration);
    expect(page.reverseTransitionDuration, settingsSlideReverseDuration);
  });

  testWidgets('tombol kembali menutup halaman pengaturan', (tester) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsNothing);
    expect(find.text('stub-profil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan versi dari metadata aplikasi', (tester) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).last;
    final versionRow = find.byKey(const ValueKey('settings-app-version'));
    await tester.scrollUntilVisible(versionRow, 200, scrollable: scrollable);
    expect(find.text('Versi Aplikasi'), findsOneWidget);
    expect(find.text('0.1.0 (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('versi tidak tersedia tidak mengarang nomor versi', (
    tester,
  ) async {
    const page = SettingsPage(appInfoRepository: _FakeAppInfo(null));
    await openSettings(tester, page: page);
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-app-version')),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Tidak tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kebijakan privasi membuka dokumen hukum yang tersedia', (
    tester,
  ) async {
    final router = await openSettings(tester);
    await tester.pumpAndSettle();

    final privacyRow = find.byKey(const ValueKey('settings-privacy'));
    await tester.scrollUntilVisible(
      privacyRow,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(privacyRow);
    await tester.pumpAndSettle();
    await tester.tap(privacyRow);
    await tester.pumpAndSettle();

    expect(find.byType(LegalPage), findsOneWidget);
    expect(
      tester.widget<LegalPage>(find.byType(LegalPage)).documentKey,
      'privacy',
    );

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('ketentuan penggunaan membuka dokumen hukum yang tersedia', (
    tester,
  ) async {
    final router = await openSettings(tester);
    await tester.pumpAndSettle();

    final termsRow = find.byKey(const ValueKey('settings-terms'));
    await tester.scrollUntilVisible(
      termsRow,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(termsRow);
    await tester.pumpAndSettle();
    await tester.tap(termsRow);
    await tester.pumpAndSettle();

    expect(find.byType(LegalPage), findsOneWidget);
    expect(
      tester.widget<LegalPage>(find.byType(LegalPage)).documentKey,
      'terms',
    );

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  Future<void> tapLogout(WidgetTester tester) async {
    final logout = find.byKey(const ValueKey('settings-logout'));
    await tester.scrollUntilVisible(
      logout,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
  }

  testWidgets('tamu tidak melihat kelompok akun atau aksi keluar', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings-logout')), findsNothing);
    expect(find.byKey(const ValueKey('settings-delete-account')), findsNothing);
    expect(find.byIcon(Icons.logout), findsNothing);
  });

  testWidgets('keluar meminta konfirmasi dan Batal menjaga sesi', (
    tester,
  ) async {
    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    await tapLogout(tester);

    expect(
      find.byKey(const ValueKey('settings-logout-dialog')),
      findsOneWidget,
    );
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(find.text('Batal'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings-logout-cancel')),
        matching: find.byIcon(Icons.close),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings-logout-confirm')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('settings-logout-cancel')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings-logout-dialog')), findsNothing);
    expect(AuthController.instance.signedIn, isTrue);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('keluar menghapus sesi dan tidak menyisakan halaman Profil', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    AuthController.instance.setSignedIn(true);
    final router = await openSettings(tester);
    await tester.pumpAndSettle();

    await tapLogout(tester);
    await tester.tap(find.byKey(const ValueKey('settings-logout-confirm')));
    await tester.pumpAndSettle();

    expect(AuthController.instance.signedIn, isFalse);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SettingsPage), findsNothing);
    expect(router.canPop(), isFalse);
  });

  testWidgets('kegagalan keluar menampilkan pesan dan tetap di pengaturan', (
    tester,
  ) async {
    AuthController.instance.setSignedIn(true);
    final page = SettingsPage(
      appInfoRepository: const _FakeAppInfo(),
      onSignOut: _failingSignOut,
    );
    await openSettings(tester, page: page);
    await tester.pumpAndSettle();

    await tapLogout(tester);
    await tester.tap(find.byKey(const ValueKey('settings-logout-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal keluar. Coba lagi.'), findsOneWidget);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-logout')), findsOneWidget);
    expect(AuthController.instance.signedIn, isTrue);
  });

  testWidgets('proses keluar tidak dapat dipicu dua kali', (tester) async {
    AuthController.instance.setSignedIn(true);
    final completer = Completer<void>();
    final page = SettingsPage(
      appInfoRepository: const _FakeAppInfo(),
      onSignOut: () => completer.future,
    );
    await openSettings(tester, page: page);
    await tester.pumpAndSettle();

    await tapLogout(tester);
    await tester.tap(find.byKey(const ValueKey('settings-logout-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final logoutButton = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('settings-logout')),
    );
    expect(logoutButton.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-logout-dialog')), findsNothing);

    completer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('pengaturan tetap rapi di 360dp dengan teks 200 persen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).last;
    for (final key in const [
      'settings-language-tile',
      'settings-interests',
      'settings-notif-action-reminders',
      'settings-notif-project-updates',
      'settings-notif-report-status',
      'settings-group-about',
      'settings-logout',
      'settings-delete-account',
    ]) {
      final item = find.byKey(ValueKey(key));
      await tester.scrollUntilVisible(item, 200, scrollable: scrollable);
      expect(item, findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('di jendela lebar isi pengaturan sejajar kolom 840dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AuthController.instance.setSignedIn(true);
    await openSettings(tester);
    await tester.pumpAndSettle();

    final group = tester.getRect(
      find.byKey(const ValueKey('settings-group-preferences')),
    );
    expect(group.width, lessThanOrEqualTo(840));
    expect(group.center.dx, moreOrLessEquals(640, epsilon: 1));
  });

  testWidgets('label pengaturan tersedia dalam bahasa Inggris', (tester) async {
    AuthController.instance.setSignedIn(true);
    await openSettings(tester, locale: const Locale('en'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Manage your preferences and account'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('About the app'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Interests'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Action reminders'), findsOneWidget);
    expect(find.text('Project updates'), findsOneWidget);
    expect(find.text('Report status'), findsOneWidget);
    expect(find.text('App version'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms of Use'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-delete-account')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
  });
}
