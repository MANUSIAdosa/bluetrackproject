import 'package:blue_track/features/actions/data/action_repository.dart';
import 'package:blue_track/features/actions/domain/action_item.dart';
import 'package:blue_track/features/actions/presentation/actions_page.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_card.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_card_skeleton.dart';
import 'package:blue_track/shared/widgets/empty_state.dart';
import 'package:blue_track/shared/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/action_fixtures.dart';
import 'support/test_harness.dart';

/// Three actions with different content lengths, used by the responsive
/// layout tests: identical cards would hide a wrong column count.
List<ActionItem> _responsiveItems() => [
  buildAction(
    id: 'a01',
    title:
        'Restorasi Terumbu Karang di Kepulauan Seribu untuk Pemulihan '
        'Ekosistem Pesisir Berkelanjutan',
    type: ActionType.coralRestoration,
    locationName: 'Pulau Pramuka, Kepulauan Seribu, DKI Jakarta',
    organizerName: 'Yayasan Konservasi Laut Nusantara Indonesia Timur',
    quota: 20,
    registered: 20,
  ),
  buildAction(
    id: 'a02',
    title: 'Bersih Pantai',
    type: ActionType.wildlifeMonitoring,
    locationName: 'Kuta',
    organizerName: 'Komunitas',
    quota: 15,
    registered: 9,
  ),
  buildAction(
    id: 'a03',
    title: 'Sekolah Laut untuk Anak Pesisir',
    type: ActionType.education,
    locationName: 'Pulau Tidung, Kepulauan Seribu',
    organizerName: 'Pendidikan Bahari Nusantara',
  ),
];

void main() {
  setUp(() {
    // The page reads the participation store on load; keep it off the
    // platform channel in widget tests.
    SharedPreferences.setMockInitialValues({});
  });

  test('mock repository loads every action sorted by start time', () async {
    final actions = await const MockActionRepository(delay: Duration.zero)
        .getActions();

    expect(actions, hasLength(30));
    expect(actions.map((a) => a.id).toSet(), hasLength(actions.length));
    expect(actions.map((a) => a.startsAt.weekday).toSet(), hasLength(7));
    for (final (day, count, themes) in [
      (18, 3, 2),
      (20, 2, 1),
      (26, 6, 5),
      (27, 2, 2),
    ]) {
      final items = actions.where(
        (a) => DateUtils.isSameDay(a.startsAt, DateTime(2026, 12, day)),
      );
      expect(items, hasLength(count));
      expect(items.map((a) => a.type).toSet(), hasLength(themes));
    }
    expect(actions.first.id, 'a01');
    for (var i = 1; i < actions.length; i++) {
      expect(
        actions[i].startsAt.isBefore(actions[i - 1].startsAt),
        isFalse,
        reason: 'actions must arrive sorted by start time',
      );
    }
  });

  testWidgets('shows skeleton cards while loading', (tester) async {
    final repository = ControlledActionRepository();

    await tester.pumpWidget(wrapPage(ActionsPage(repository: repository)));
    await tester.pump();

    expect(find.byKey(const ValueKey('actions.loading')), findsOneWidget);
    expect(find.byType(ActionCardSkeleton), findsAtLeastNWidgets(1));
    expect(find.byType(ActionCard), findsNothing);

    repository.completer.complete([buildAction()]);
    await tester.pumpAndSettle();

    expect(find.byType(ActionCard), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapPage(ActionsPage(repository: FakeActionRepository(const []))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Belum ada aksi yang tersedia saat ini.'), findsOneWidget);
  });

  testWidgets('shows the error state and retries', (tester) async {
    final repository = FlakyActionRepository([buildAction()]);

    await tester.pumpWidget(wrapPage(ActionsPage(repository: repository)));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text('Aksi tidak dapat dimuat.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorState), findsNothing);
    expect(find.byType(ActionCard), findsOneWidget);
  });

  testWidgets('opens the existing action detail route from a card', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/actions',
      routes: [
        GoRoute(
          path: '/actions',
          builder: (context, state) =>
              ActionsPage(repository: FakeActionRepository([buildAction()])),
        ),
        GoRoute(
          path: '/actions/:id',
          builder: (context, state) =>
              Scaffold(body: Text('Detail ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('actionCard.a01')));
    await tester.pumpAndSettle();

    expect(find.text('Detail a01'), findsOneWidget);
  });

  testWidgets('renders English copy from the active locale', (tester) async {
    await tester.pumpWidget(
      wrapPage(
        ActionsPage(repository: FakeActionRepository([buildAction()])),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Action'), findsOneWidget);
    expect(find.text('Beach Cleanup'), findsOneWidget);
    expect(find.textContaining('7:00'), findsOneWidget);
    expect(find.text('28 of 40 · 12 left'), findsOneWidget);
  });

  testWidgets('renders long cards on one column at 320dp without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      wrapPage(
        ActionsPage(repository: FakeActionRepository(_responsiveItems())),
      ),
    );
    await tester.pumpAndSettle();

    final first = find.byKey(const ValueKey('actionCard.a01'));
    final second = find.byKey(const ValueKey('actionCard.a02'));

    // One column: the second card sits below the first and shares its width.
    expect(
      tester.getTopLeft(second).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.getTopLeft(second).dx, tester.getTopLeft(first).dx);

    // Content height: no two cards in the column share a forced extent.
    expect(
      tester.getSize(first).height,
      isNot(closeTo(tester.getSize(second).height, 0.1)),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses two columns from 600dp', (tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapPage(
        ActionsPage(repository: FakeActionRepository(_responsiveItems())),
      ),
    );
    await tester.pumpAndSettle();

    final first = find.byKey(const ValueKey('actionCard.a01'));
    final second = find.byKey(const ValueKey('actionCard.a02'));
    final third = find.byKey(const ValueKey('actionCard.a03'));

    expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
    expect(
      tester.getTopLeft(second).dx,
      greaterThan(tester.getTopLeft(first).dx),
    );
    expect(
      tester.getSize(first).width,
      closeTo(tester.getSize(second).width, 0.1),
    );
    // Equal heights keep the row tidy even though the cards hold different
    // amounts of text.
    expect(
      tester.getSize(first).height,
      closeTo(tester.getSize(second).height, 0.1),
    );
    // Both action hints sit on the same baseline, so the row reads as a unit.
    expect(
      tester
          .getBottomLeft(
            find.descendant(of: first, matching: find.textContaining('Lihat')),
          )
          .dy,
      closeTo(
        tester
            .getBottomLeft(
              find.descendant(
                of: second,
                matching: find.textContaining('Lihat'),
              ),
            )
            .dy,
        0.1,
      ),
    );
    expect(
      tester.getTopLeft(third).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('marks registered actions from the participation store', (
    tester,
  ) async {
    final store = InMemoryActionParticipationStore();
    await store.setRegistered('a01', true);

    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository([
            buildAction(id: 'a01'),
            buildAction(id: 'a02'),
          ]),
          participationStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('actionCard.a01')),
        matching: find.text('Terdaftar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('actionCard.a02')),
        matching: find.text('Terdaftar'),
      ),
      findsNothing,
    );
  });

  testWidgets('Participate Action tab lists only joined actions', (
    tester,
  ) async {
    final items = [
      buildAction(id: 'a01', title: 'Bersih Pantai Kuta'),
      buildAction(id: 'a03', title: 'Tanam Mangrove di Muara Angke'),
    ];
    final store = InMemoryActionParticipationStore();
    await store.setRegistered('a03', true);

    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository(items),
          participationStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('actionCard.a01')), findsOneWidget);

    await tester.tap(find.text('Aksi yang Diikuti'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('actionCard.a03')), findsOneWidget);
    expect(find.byKey(const ValueKey('actionCard.a01')), findsNothing);
  });

  testWidgets(
    'Participate Action shows an empty state without joined actions',
    (tester) async {
      await tester.pumpWidget(
        wrapPage(
          ActionsPage(
            repository: FakeActionRepository([buildAction(id: 'a01')]),
            participationStore: InMemoryActionParticipationStore(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Aksi yang Diikuti'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Belum ada aksi yang kamu ikuti. Aksi dari tab Agenda akan muncul '
          'di sini.',
        ),
        findsOneWidget,
      );
      expect(find.text('Lihat Agenda'), findsOneWidget);
      expect(find.byKey(const ValueKey('actionCard.a01')), findsNothing);
    },
  );

  testWidgets('empty Participate Action links back to the Agenda tab', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository([buildAction(id: 'a01')]),
          participationStore: InMemoryActionParticipationStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aksi yang Diikuti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat Agenda'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('actionCard.a01')), findsOneWidget);
  });

  testWidgets('reloads joined actions when switching back to the tab', (
    tester,
  ) async {
    final store = InMemoryActionParticipationStore();
    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository([buildAction(id: 'a01')]),
          participationStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aksi yang Diikuti'));
    await tester.pumpAndSettle();
    expect(find.text('Lihat Agenda'), findsOneWidget);

    await store.setRegistered('a01', true);
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aksi yang Diikuti'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('actionCard.a01')), findsOneWidget);
    expect(find.text('Lihat Agenda'), findsNothing);
  });

  testWidgets('renders the English Participate Action tab and empty copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository([buildAction(id: 'a01')]),
          participationStore: InMemoryActionParticipationStore(),
        ),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Participate Action'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'You have not joined any actions yet. Actions from the Agenda tab '
        'will appear here.',
      ),
      findsOneWidget,
    );
    expect(find.text('View Agenda'), findsOneWidget);
  });

  testWidgets('both sub-tabs fit at 320dp with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      wrapPage(
        ActionsPage(
          repository: FakeActionRepository([buildAction(id: 'a01')]),
          participationStore: InMemoryActionParticipationStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aksi yang Diikuti'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Aksi yang Diikuti'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('gerbang Komunitas Pesisir di baris tab', () {
    Future<GoRouter> pumpGate(
      WidgetTester tester, {
      required double width,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final router = GoRouter(
        initialLocation: '/actions',
        routes: [
          GoRoute(
            path: '/actions',
            builder: (context, state) => ActionsPage(
              repository: FakeActionRepository([buildAction()]),
              participationStore: InMemoryActionParticipationStore(),
            ),
          ),
          GoRoute(
            path: '/communities',
            builder: (context, state) =>
                const Scaffold(body: Text('stub-communities')),
          ),
        ],
      );
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();
      return router;
    }

    final gate = find.byKey(const ValueKey('actions.communities'));
    final joinedTab = find.byKey(const ValueKey('actions.tab.joined'));

    // Widths below are for the test font, which is wider than Plus Jakarta
    // Sans; the page measures the real labels, so the tiers hold for both.

    testWidgets('berlabel di samping tab Aksi yang Diikuti bila muat', (
      tester,
    ) async {
      await pumpGate(tester, width: 640);

      expect(gate, findsOneWidget);
      expect(
        find.descendant(of: gate, matching: find.text('Komunitas')),
        findsOneWidget,
      );
      final joined = tester.getRect(joinedTab);
      final gateRect = tester.getRect(gate);
      // Same row, right of the tabs, never covering them.
      expect(gateRect.center.dy, closeTo(joined.center.dy, 4));
      expect(gateRect.left, greaterThanOrEqualTo(joined.right));
      expect(gateRect.right, lessThanOrEqualTo(640 - 16 + 0.5));
      expect(tester.getSize(gate).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });

    testWidgets('menjadi ikon bertooltip di baris tab saat agak sempit', (
      tester,
    ) async {
      await pumpGate(tester, width: 500);

      expect(gate, findsOneWidget);
      expect(find.byTooltip('Buka Komunitas Pesisir'), findsOneWidget);
      expect(
        find.descendant(of: gate, matching: find.text('Komunitas')),
        findsNothing,
      );
      final joined = tester.getRect(joinedTab);
      final gateRect = tester.getRect(gate);
      expect(gateRect.center.dy, closeTo(joined.center.dy, 4));
      // Both tabs stay fully visible beside the icon.
      expect(joined.right, lessThanOrEqualTo(gateRect.left));
      expect(tester.getSize(gate).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(gate).height, greaterThanOrEqualTo(48));
    });

    testWidgets('pindah ke baris judul saat tab butuh seluruh lebar', (
      tester,
    ) async {
      await pumpGate(tester, width: 320, textScale: 1.3);

      // One gate only, above the tabs, which keep the full row.
      expect(gate, findsOneWidget);
      expect(find.byTooltip('Buka Komunitas Pesisir'), findsOneWidget);
      expect(
        tester.getRect(gate).bottom,
        lessThanOrEqualTo(tester.getRect(joinedTab).top + 1),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('membuka /communities dan bisa kembali', (tester) async {
      final router = await pumpGate(tester, width: 640);

      await tester.tap(gate);
      await tester.pumpAndSettle();
      expect(find.text('stub-communities'), findsOneWidget);
      expect(router.canPop(), isTrue);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(ActionsPage), findsOneWidget);
    });
  });
}
