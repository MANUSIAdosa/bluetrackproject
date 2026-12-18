import 'dart:async';

import 'package:blue_track/core/router/page_transitions.dart';
import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/features/settings/presentation/settings_page.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/impact/data/impact_repository.dart';
import 'package:blue_track/features/impact/domain/impact_overview.dart';
import 'package:blue_track/features/profile/presentation/profile_page.dart';
import 'package:blue_track/shared/widgets/login_prompt_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/test_harness.dart';

String _token(String identifier) => 'mock-token-$identifier-1700000000000';

/// Totals shaped like the real P09 repository output, with only the three
/// Profile cards varying between tests.
ImpactOverview _overview({
  int reports = 0,
  int actions = 0,
  int supportAmount = 0,
}) => ImpactOverview(
  summary: ImpactSummary(
    reports: reports,
    actions: actions,
    wasteKg: 0,
    supportAmount: supportAmount,
  ),
  goal: const ImpactGoal(month: null, completed: 0, target: 0, progress: 0),
  sixMonths: const [],
  twelveMonths: const [],
  months: const [],
);

class _FakeImpactRepository implements ImpactRepository {
  _FakeImpactRepository([this._handler]);

  /// Receives the 1-based call number so retry tests can fail once.
  final Future<ImpactOverview> Function(int call)? _handler;
  int calls = 0;

  @override
  Future<ImpactOverview> getOverview() {
    calls++;
    return _handler?.call(calls) ?? Future.value(_overview());
  }
}

void _setPhoneView(WidgetTester tester, {double textScale = 1}) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _pumpSignedInProfile(
  WidgetTester tester,
  String identifier, {
  ImpactRepository? impactRepository,
}) async {
  FlutterSecureStorage.setMockInitialValues({'auth_token': _token(identifier)});
  AuthController.instance.setSignedIn(true);
  await tester.pumpWidget(
    wrapPage(
      ProfilePage(
        impactRepository: impactRepository ?? _FakeImpactRepository(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Minimal mirror of the app router for the shortcut tests: `/actions` is a
/// [StatefulShellRoute] branch, the other destinations are standalone pages.
GoRouter _shortcutRouter() {
  return GoRouter(
    initialLocation: Routes.profile,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => Scaffold(
          body: shell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: shell.goBranch,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                label: 'Jelajahi',
              ),
              NavigationDestination(
                icon: Icon(Icons.task_alt_outlined),
                label: 'Aksi',
              ),
              NavigationDestination(
                icon: Icon(Icons.volunteer_activism_outlined),
                label: 'Dampakku',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Profil',
              ),
            ],
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.explore,
                builder: (context, state) => const Text('stub-explore'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.actionAgenda,
                builder: (context, state) =>
                    const Scaffold(body: Center(child: Text('stub-aksi'))),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.impact,
                builder: (context, state) => const Text('stub-impact'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => ProfilePage(
                  identityLoader: () async => const AccountIdentity(
                    displayName: 'Rina Putri',
                    identifier: 'rina.putri@example.com',
                  ),
                  impactRepository: _FakeImpactRepository(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.myReports,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-my-reports'))),
      ),
      GoRoute(
        path: Routes.report,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-report'))),
      ),
      GoRoute(
        path: Routes.interests,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-interests'))),
      ),
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-notifications'))),
      ),
      GoRoute(
        path: Routes.communities,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-communities'))),
      ),
      GoRoute(
        path: Routes.learn,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('stub-learn'))),
      ),
      GoRoute(
        path: Routes.settings,
        pageBuilder: (context, state) =>
            slideUpPage(key: state.pageKey, child: const SettingsPage()),
      ),
    ],
  );
}

Future<GoRouter> _pumpShortcutRouter(
  WidgetTester tester, {
  bool signedIn = true,
}) async {
  FlutterSecureStorage.setMockInitialValues(
    signedIn ? {'auth_token': _token('rina.putri@example.com')} : {},
  );
  AuthController.instance.setSignedIn(signedIn);

  final router = _shortcutRouter();
  await tester.pumpWidget(wrapRouter(router));
  await tester.pumpAndSettle();
  return router;
}

/// Scrolls a shortcut row into view before tapping it.
Future<void> _tapShortcut(WidgetTester tester, String key) async {
  final row = find.byKey(ValueKey(key));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Every Profil destination, top to bottom. Agenda Aksi and Komunitas Pesisir
/// share one row, side by side.
const _shortcutKeys = [
  'profile-shortcut-reports',
  'profile-shortcut-report',
  'profile-shortcut-actions',
  'profile-shortcut-communities',
  'profile-shortcut-notifications',
  'profile-shortcut-learn',
  'profile-settings-menu',
];

/// One key per row (the paired Komunitas tile shares Agenda Aksi's row).
final _rowKeys = [
  for (final key in _shortcutKeys)
    if (key != 'profile-shortcut-communities') key,
];

const _shortcutLabels = {
  'profile-shortcut-reports': 'Laporan Saya',
  'profile-shortcut-actions': 'Agenda Aksi',
  'profile-shortcut-communities': 'Komunitas Pesisir',
  'profile-shortcut-report': 'Lapor Temuan',
  'profile-shortcut-notifications': 'Notifikasi',
  'profile-shortcut-learn': 'Belajar',
  'profile-settings-menu': 'Pengaturan',
};

void main() {
  setUp(() {
    // Signing out deletes the mock token through flutter_secure_storage, which
    // has no platform implementation under `flutter test`.
    FlutterSecureStorage.setMockInitialValues({});
    AuthController.instance.setSignedIn(false);
  });

  tearDown(() => AuthController.instance.setSignedIn(false));

  testWidgets('tamu melihat manfaat masuk tanpa identitas atau tombol keluar', (
    tester,
  ) async {
    await tester.pumpWidget(wrapPage(const ProfilePage()));
    await tester.pumpAndSettle();

    final prompt = tester.widget<LoginPromptCard>(find.byType(LoginPromptCard));
    expect(prompt.returnLocation, '/profile');
    expect(find.text('Masuk untuk melihat kontribusimu'), findsOneWidget);
    expect(
      find.text(
        'Masuk ke akun BlueTrack untuk melihat informasi profil dan aktivitas kontribusimu.',
      ),
      findsOneWidget,
    );
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-account-card')), findsNothing);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets(
    'login email menampilkan nama, kontak, inisial, dan avatar 72dp',
    (tester) async {
      await _pumpSignedInProfile(tester, 'rina.putri@example.com');

      expect(find.text('Rina Putri'), findsOneWidget);
      expect(find.text('rina.putri@example.com'), findsOneWidget);
      expect(find.text('RP'), findsOneWidget);
      expect(find.byIcon(Icons.mail_outline), findsOneWidget);
      expect(find.bySemanticsLabel('Avatar Rina Putri'), findsOneWidget);

      final avatar = find.descendant(
        of: find.byKey(const ValueKey('profile-account-card')),
        matching: find.byType(CircleAvatar),
      );
      expect(tester.getSize(avatar), const Size(72, 72));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('login nomor HP memakai nama fallback dan ikon person', (
    tester,
  ) async {
    const phone = '+6281234567890';
    await _pumpSignedInProfile(tester, phone);

    expect(find.text('Pengguna BlueTrack'), findsOneWidget);
    expect(find.text(phone), findsOneWidget);
    expect(find.byIcon(Icons.phone_outlined), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('profile-account-card')),
        matching: find.byIcon(Icons.person),
      ),
      findsOneWidget,
    );
    expect(find.text('PB'), findsNothing);
  });

  testWidgets('nama yang kosong memakai fallback tanpa mengarang kontak', (
    tester,
  ) async {
    await _pumpSignedInProfile(tester, '8123456789');

    expect(find.text('Pengguna BlueTrack'), findsOneWidget);
    expect(find.text('8123456789'), findsOneWidget);
    expect(find.byIcon(Icons.mail_outline), findsNothing);
  });

  testWidgets('loading memakai skeleton berbentuk account card', (
    tester,
  ) async {
    final gate = Completer<AccountIdentity>();
    var loads = 0;
    AuthController.instance.setSignedIn(true);

    await tester.pumpWidget(
      wrapPage(
        ProfilePage(
          identityLoader: () {
            loads++;
            return gate.future;
          },
          impactRepository: _FakeImpactRepository(),
        ),
      ),
    );
    await tester.pump();

    expect(loads, 1);
    expect(
      find.byKey(const ValueKey('profile-account-loading')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Memuat informasi akun'), findsOneWidget);
    expect(find.text('Rina Putri'), findsNothing);

    gate.complete(
      const AccountIdentity(
        displayName: 'Rina Putri',
        identifier: 'rina.putri@example.com',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-account-loading')), findsNothing);
    expect(find.text('Rina Putri'), findsOneWidget);
  });

  testWidgets('error memakai pesan ramah dan retry memuat ulang identitas', (
    tester,
  ) async {
    var attempt = 0;
    Completer<AccountIdentity>? retryGate;

    Future<AccountIdentity> loader() {
      attempt++;
      if (attempt == 1) {
        return Future<AccountIdentity>.error(StateError('storage read failed'));
      }
      retryGate = Completer<AccountIdentity>();
      return retryGate!.future;
    }

    AuthController.instance.setSignedIn(true);
    await tester.pumpWidget(
      wrapPage(
        ProfilePage(
          identityLoader: loader,
          impactRepository: _FakeImpactRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-account-error')), findsOneWidget);
    expect(
      find.text('Informasi akun belum dapat dimuat. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('profile-account-loading')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('profile-account-error')), findsNothing);

    retryGate!.complete(
      const AccountIdentity(
        displayName: 'Rina Putri',
        identifier: 'rina.putri@example.com',
      ),
    );
    await tester.pumpAndSettle();

    expect(attempt, 2);
    expect(find.text('Rina Putri'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-account-error')), findsNothing);
  });

  testWidgets('logout membuang identitas lama dan login baru membaca ulang', (
    tester,
  ) async {
    await _pumpSignedInProfile(tester, 'rina.putri@example.com');
    expect(find.text('Rina Putri'), findsOneWidget);

    AuthController.instance.setSignedIn(false);
    await tester.pump();

    expect(find.text('Rina Putri'), findsNothing);
    expect(find.text('rina.putri@example.com'), findsNothing);
    expect(find.byType(LoginPromptCard), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);

    FlutterSecureStorage.setMockInitialValues({
      'auth_token': _token('+6281234567890'),
    });
    AuthController.instance.setSignedIn(true);
    await tester.pumpAndSettle();

    expect(find.text('Pengguna BlueTrack'), findsOneWidget);
    expect(find.text('+6281234567890'), findsOneWidget);
    expect(find.text('Rina Putri'), findsNothing);
  });

  testWidgets('pintasan profil tetap tampil saat belum masuk', (tester) async {
    await tester.pumpWidget(wrapPage(const ProfilePage()));
    await tester.pump();

    expect(find.byType(LoginPromptCard), findsOneWidget);
    expect(find.text('Aksi lingkungan'), findsOneWidget);
    expect(find.text('Lainnya'), findsOneWidget);
    expect(find.text('Laporan Saya'), findsOneWidget);
    expect(find.text('Agenda Aksi'), findsOneWidget);
    expect(find.text('Lapor Temuan'), findsOneWidget);
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Belajar'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    // Guests have no totals, so the support group is not shown.
    expect(find.text('Dukungan dana'), findsNothing);
    // Interests are a preference: they live in Pengaturan, not on Profil.
    expect(find.text('Minat'), findsNothing);
    expect(find.text('P17'), findsNothing);
  });

  testWidgets(
    'header tetap aman pada 360dp, teks 200 persen, dan teks panjang',
    (tester) async {
      _setPhoneView(tester, textScale: 2);
      const identifier =
          'alexandra.konstantinopolis.with.a.very.long.name'
          '@a-very-long-environmental-organisation.example.com';
      await _pumpSignedInProfile(tester, identifier);

      expect(
        find.byKey(const ValueKey('profile-account-card')),
        findsOneWidget,
      );
      expect(find.text(identifier), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ringkasan dikelompokkan per dukungan dana dan aksi', (
    tester,
  ) async {
    await _pumpSignedInProfile(
      tester,
      'rina.putri@example.com',
      impactRepository: _FakeImpactRepository(
        (_) async =>
            _overview(reports: 40, actions: 25, supportAmount: 1850000),
      ),
    );

    Finder inGroup(String group, String key) => find.descendant(
      of: find.byKey(ValueKey(group)),
      matching: find.byKey(ValueKey(key)),
    );
    expect(
      inGroup('profile-group-support', 'profile-summary-support'),
      findsOneWidget,
    );
    expect(
      inGroup('profile-group-actions', 'profile-summary-reports'),
      findsOneWidget,
    );
    expect(
      inGroup('profile-group-actions', 'profile-summary-actions'),
      findsOneWidget,
    );
    expect(find.text('Dukungan dana'), findsOneWidget);
    expect(find.text('Aksi lingkungan'), findsOneWidget);

    // Support is a Rupiah amount, never a count of donations.
    expect(find.text('Rp1.850.000'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);

    expect(find.text('Total dukungan'), findsOneWidget);
    expect(find.text('Aksi diikuti'), findsOneWidget);
    expect(find.text('Laporan terkirim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nominal dukungan memakai pemisah ribuan Indonesia', (
    tester,
  ) async {
    await _pumpSignedInProfile(
      tester,
      'rina.putri@example.com',
      impactRepository: _FakeImpactRepository(
        (_) async => _overview(supportAmount: 150000),
      ),
    );

    expect(find.text('Rp150.000'), findsOneWidget);
  });

  testWidgets('nilai nol tampil sebagai Rp0 dan 0, bukan kartu kosong', (
    tester,
  ) async {
    await _pumpSignedInProfile(tester, 'rina.putri@example.com');

    expect(find.text('Rp0'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('profile-summary-support')),
      findsOneWidget,
    );
  });

  testWidgets('tamu tidak melihat ringkasan kontribusi', (tester) async {
    final repository = _FakeImpactRepository();
    await tester.pumpWidget(
      wrapPage(ProfilePage(impactRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginPromptCard), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-group-support')), findsNothing);
    expect(find.text('Laporan terkirim'), findsNothing);
    expect(repository.calls, 0);
  });

  testWidgets(
    'loading ringkasan memakai skeleton tanpa menyembunyikan header',
    (tester) async {
      final gate = Completer<ImpactOverview>();
      AuthController.instance.setSignedIn(true);

      await tester.pumpWidget(
        wrapPage(
          ProfilePage(
            identityLoader: () async => const AccountIdentity(
              displayName: 'Rina Putri',
              identifier: 'rina.putri@example.com',
            ),
            impactRepository: _FakeImpactRepository((_) => gate.future),
          ),
        ),
      );
      // Two pumps: the header's FutureBuilder resolves one frame after mount.
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const ValueKey('profile-group-support')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('profile-summary-loading')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Memuat ringkasan kontribusi'),
        findsOneWidget,
      );
      // The account header from Step 1A keeps rendering while totals load.
      expect(
        find.byKey(const ValueKey('profile-account-card')),
        findsOneWidget,
      );
      expect(find.text('Rina Putri'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('profile-summary-support')),
        findsNothing,
      );

      gate.complete(_overview(reports: 3, actions: 2, supportAmount: 50000));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('profile-summary-loading')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('profile-summary-support')),
        findsOneWidget,
      );
      expect(find.text('Rp50.000'), findsOneWidget);
    },
  );

  testWidgets('error ringkasan menyediakan Coba lagi yang membaca ulang', (
    tester,
  ) async {
    final retryGate = Completer<ImpactOverview>();
    final repository = _FakeImpactRepository((call) {
      if (call == 1) {
        return Future<ImpactOverview>.error(StateError('asset read failed'));
      }
      return retryGate.future;
    });
    AuthController.instance.setSignedIn(true);

    await tester.pumpWidget(
      wrapPage(ProfilePage(impactRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-summary-error')), findsOneWidget);
    expect(
      find.text('Ringkasan kontribusi belum dapat dimuat. Silakan coba lagi.'),
      findsOneWidget,
    );
    // A failed totals read never hides the account card.
    expect(find.byKey(const ValueKey('profile-account-card')), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('profile-summary-loading')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('profile-summary-error')), findsNothing);

    retryGate.complete(
      _overview(reports: 4, actions: 1, supportAmount: 100000),
    );
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.byKey(const ValueKey('profile-summary-error')), findsNothing);
    expect(find.text('Rp100.000'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('angka ringkasan tetap terbaca pada 360dp dan teks 200 persen', (
    tester,
  ) async {
    _setPhoneView(tester, textScale: 2);
    await _pumpSignedInProfile(
      tester,
      'rina.putri@example.com',
      impactRepository: _FakeImpactRepository(
        (_) async =>
            _overview(reports: 40, actions: 25, supportAmount: 1850000),
      ),
    );

    final support = tester.getRect(
      find.byKey(const ValueKey('profile-summary-support')),
    );
    final actions = tester.getRect(
      find.byKey(const ValueKey('profile-summary-actions')),
    );
    final reports = tester.getRect(
      find.byKey(const ValueKey('profile-summary-reports')),
    );

    // Support has its own group above; reports and actions share one row.
    expect(reports.top, actions.top);
    expect(reports.top, greaterThan(support.bottom));
    expect(actions.left, greaterThan(reports.right));
    expect(find.text('Rp1.850.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil menampilkan tiga kelompok berurutan', (tester) async {
    await _pumpShortcutRouter(tester);

    final groupTops = [
      for (final key in const [
        'profile-group-support',
        'profile-group-actions',
        'profile-group-other',
      ])
        tester.getRect(find.byKey(ValueKey(key))).top,
    ];
    expect(groupTops[1], greaterThan(groupTops[0]));
    expect(groupTops[2], greaterThan(groupTops[1]));

    for (final key in _shortcutKeys) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
      expect(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.text(_shortcutLabels[key]!),
        ),
        findsOneWidget,
        reason: key,
      );
    }

    final tops = [
      for (final key in _rowKeys) tester.getRect(find.byKey(ValueKey(key))).top,
    ];
    for (var index = 1; index < tops.length; index++) {
      expect(tops[index], greaterThan(tops[index - 1]));
    }

    // Komunitas Pesisir sits beside Agenda Aksi: same row, equal halves.
    final actions = tester.getRect(
      find.byKey(const ValueKey('profile-shortcut-actions')),
    );
    final communities = tester.getRect(
      find.byKey(const ValueKey('profile-shortcut-communities')),
    );
    expect(communities.top, actions.top);
    expect(communities.height, actions.height);
    expect(communities.left, greaterThan(actions.right - 1));
    expect(communities.width, closeTo(actions.width, 1));

    // Each group title sits above its own rows.
    expect(
      tester.getRect(find.text('Aksi lingkungan')).top,
      lessThan(tops.first),
    );
    expect(tester.getRect(find.text('Lainnya')).top, greaterThan(tops[2]));
    expect(tester.getRect(find.text('Lainnya')).top, lessThan(tops[3]));
    expect(find.text('Minat'), findsNothing);
  });

  testWidgets(
    'setiap baris pintasan punya ikon, chevron, dan tinggi minimal 56',
    (tester) async {
      await _pumpShortcutRouter(tester);

      for (final key in _shortcutKeys) {
        final row = find.byKey(ValueKey(key));
        expect(
          tester.getSize(row).height,
          greaterThanOrEqualTo(56),
          reason: key,
        );
        expect(
          find.descendant(of: row, matching: find.byType(Icon)),
          findsNWidgets(2),
          reason: key,
        );
        expect(
          find.descendant(of: row, matching: find.byIcon(Icons.chevron_right)),
          findsOneWidget,
          reason: key,
        );
      }
    },
  );

  testWidgets('empat pintasan membuka halaman tujuan dan kembali ke profil', (
    tester,
  ) async {
    final router = await _pumpShortcutRouter(tester);

    const targets = {
      'profile-shortcut-reports': 'stub-my-reports',
      'profile-shortcut-report': 'stub-report',
      'profile-shortcut-notifications': 'stub-notifications',
      'profile-shortcut-learn': 'stub-learn',
      'profile-shortcut-communities': 'stub-communities',
    };

    for (final entry in targets.entries) {
      await _tapShortcut(tester, entry.key);
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      expect(router.canPop(), isTrue, reason: entry.key);

      // System back returns to Profil without leaving the shell.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    }
  });

  testWidgets('komunitas pesisir membuka /communities dan kembali ke profil', (
    tester,
  ) async {
    final router = await _pumpShortcutRouter(tester);

    await _tapShortcut(tester, 'profile-shortcut-communities');
    // The stub is registered only at Routes.communities.
    expect(find.text('stub-communities'), findsOneWidget);
    // Pushed above the shell, so it has a way back.
    expect(router.canPop(), isTrue);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('menu komunitas hanya ada satu di profil', (tester) async {
    await _pumpShortcutRouter(tester);

    expect(find.text('Komunitas Pesisir'), findsOneWidget);
    expect(find.text('Kenali penjaga pesisir'), findsOneWidget);
    expect(find.text('Aksi yang kamu ikuti'), findsOneWidget);
  });

  testWidgets('posisi scroll profil terjaga setelah membuka komunitas', (
    tester,
  ) async {
    _setPhoneView(tester);
    await _pumpShortcutRouter(tester);

    Finder scrollable() => find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-shortcut-communities')),
    );
    await tester.pumpAndSettle();
    final before = tester.state<ScrollableState>(scrollable()).position.pixels;
    expect(before, greaterThan(0));

    await tester.tap(
      find.byKey(const ValueKey('profile-shortcut-communities')),
    );
    await tester.pumpAndSettle();
    expect(find.text('stub-communities'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scrollable()).position.pixels, before);
  });

  testWidgets('pasangan menu bertumpuk rapi pada teks besar', (tester) async {
    _setPhoneView(tester, textScale: 2);
    await _pumpShortcutRouter(tester);

    final actions = find.byKey(const ValueKey('profile-shortcut-actions'));
    final communities = find.byKey(
      const ValueKey('profile-shortcut-communities'),
    );
    await tester.ensureVisible(communities);
    await tester.pumpAndSettle();

    // Full-width rows, one under the other, instead of squeezed halves.
    expect(
      tester.getRect(communities).top,
      greaterThan(tester.getRect(actions).bottom - 1),
    );
    expect(tester.getSize(communities).width, tester.getSize(actions).width);
    expect(tester.takeException(), isNull);
  });

  testWidgets('agenda aksi berpindah tab tanpa menumpuk shell', (tester) async {
    final router = await _pumpShortcutRouter(tester);

    await _tapShortcut(tester, 'profile-shortcut-actions');

    expect(find.text('stub-aksi'), findsOneWidget);
    // One shell and one bottom bar: the Aksi tab is selected, not pushed.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(router.canPop(), isFalse);
    expect(find.byType(BackButton), findsNothing);
    // The Profil tab stays alive behind the Aksi tab.
    expect(find.byType(ProfilePage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('lihat dampak dukungan berpindah ke tab Dampakku', (
    tester,
  ) async {
    final router = await _pumpShortcutRouter(tester);

    await _tapShortcut(tester, 'profile-support-impact');

    expect(find.text('stub-impact'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    expect(router.canPop(), isFalse);
  });

  testWidgets('tamu tetap bisa mengetuk semua pintasan', (tester) async {
    final router = await _pumpShortcutRouter(tester, signedIn: false);

    expect(find.byType(LoginPromptCard), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-group-support')), findsNothing);

    const pushTargets = {
      'profile-shortcut-reports': 'stub-my-reports',
      'profile-shortcut-report': 'stub-report',
      'profile-shortcut-notifications': 'stub-notifications',
      'profile-shortcut-learn': 'stub-learn',
      'profile-shortcut-communities': 'stub-communities',
    };

    for (final entry in pushTargets.entries) {
      await _tapShortcut(tester, entry.key);
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
      router.pop();
      await tester.pumpAndSettle();
    }

    await _tapShortcut(tester, 'profile-shortcut-actions');
    expect(find.text('stub-aksi'), findsOneWidget);

    // Back to Profil through the tab bar: the guest prompt is unchanged.
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPromptCard), findsOneWidget);
  });

  testWidgets('posisi scroll profil terjaga setelah pindah tab dan kembali', (
    tester,
  ) async {
    await _pumpShortcutRouter(tester);

    final scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-shortcut-actions')),
    );
    await tester.pumpAndSettle();

    final before = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(before, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('profile-shortcut-actions')));
    await tester.pumpAndSettle();
    expect(find.text('stub-aksi'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    final after = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ProfilePage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    expect(after, before);
  });

  testWidgets('pintasan tetap rapi pada 360dp dan teks 200 persen', (
    tester,
  ) async {
    _setPhoneView(tester, textScale: 2);
    await _pumpShortcutRouter(tester);

    for (final key in _shortcutKeys) {
      final row = find.byKey(ValueKey(key));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(tester.getSize(row).height, greaterThanOrEqualTo(56), reason: key);
      expect(
        find.descendant(of: row, matching: find.byIcon(Icons.chevron_right)),
        findsOneWidget,
        reason: key,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil menampilkan menu pengaturan tanpa isi pengaturan', (
    tester,
  ) async {
    await _pumpSignedInProfile(tester, 'rina.putri@example.com');

    expect(find.text('Lainnya'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    // App bar has no settings gear: the menu card is the single way in.
    expect(find.byTooltip('Pengaturan'), findsNothing);
    expect(find.byKey(const ValueKey('profile-settings-open')), findsNothing);
    // The settings content itself lives on its own page, never on Profil.
    expect(find.text('Preferensi'), findsNothing);
    expect(find.text('Tentang Aplikasi'), findsNothing);
    expect(find.text('Minat'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu pengaturan membuka halaman pengaturan', (tester) async {
    await _pumpShortcutRouter(tester);

    final menu = find.byKey(const ValueKey('profile-settings-menu'));
    expect(menu, findsOneWidget);
    expect(
      find.descendant(of: menu, matching: find.byIcon(Icons.settings_outlined)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menu, matching: find.byIcon(Icons.chevron_right)),
      findsOneWidget,
    );
    // The whole row is the tap target, the same height as every other row.
    expect(tester.getSize(menu).height, greaterThanOrEqualTo(56));

    await tester.ensureVisible(menu);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Preferensi'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('posisi scroll profil terjaga setelah membuka pengaturan', (
    tester,
  ) async {
    await _pumpShortcutRouter(tester);

    final scrollable = find
        .descendant(
          of: find.byType(ProfilePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-settings-menu')),
    );
    await tester.pumpAndSettle();

    final before = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(before, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('profile-settings-menu')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    final after = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ProfilePage),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    expect(after, before);
  });
}
