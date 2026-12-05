import 'package:blue_track/features/actions/data/action_participation_store.dart';
import 'package:blue_track/features/actions/domain/action_item.dart';
import 'package:blue_track/features/actions/presentation/actions_page.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/action_fixtures.dart';
import 'support/test_harness.dart';

final DateTime _now = DateTime(2026, 12, 5, 9);

List<ActionItem> _agendaItems() => [
  buildAction(
    id: 'a-nov',
    title: 'Bersih Pantai November',
    startsAt: DateTime(2026, 11, 8, 7),
    endsAt: DateTime(2026, 11, 8, 10),
  ),
  buildAction(
    id: 'a01',
    title: 'Bersih Pantai Kuta',
    startsAt: DateTime(2026, 12, 8, 7),
    endsAt: DateTime(2026, 12, 8, 10),
  ),
  buildAction(
    id: 'a02',
    title: 'Tanam Mangrove',
    type: ActionType.mangrovePlanting,
    startsAt: DateTime(2026, 12, 8, 13),
    endsAt: DateTime(2026, 12, 8, 16),
  ),
  buildAction(
    id: 'a03',
    title: 'Edukasi Bahari',
    type: ActionType.education,
    startsAt: DateTime(2026, 12, 15, 8),
    endsAt: DateTime(2026, 12, 15, 11),
  ),
  buildAction(
    id: 'a-jan',
    title: 'Restorasi Januari',
    startsAt: DateTime(2027, 1, 10, 8),
    endsAt: DateTime(2027, 1, 10, 11),
  ),
];

Widget _page({
  List<ActionItem>? items,
  Locale locale = const Locale('id'),
  Widget Function(Widget)? wrap,
  Set<String> joined = const <String>{},
}) {
  final page = ActionsPage(
    repository: FakeActionRepository(items ?? _agendaItems()),
    participationStore: InMemoryActionParticipationStore(
      initial: {
        for (final id in joined)
          id: const ActionParticipation(registered: true),
      },
    ),
    now: () => _now,
  );
  return wrapPage(wrap == null ? page : wrap(page), locale: locale);
}

Future<void> _openCalendar(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('actions.view.calendar')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('list stays the default view and the toggle opens the calendar', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('actions.list')), findsOneWidget);
    expect(find.byType(ActionCard), findsAtLeastNWidgets(1));
    expect(find.byKey(const ValueKey('actions.calendar')), findsNothing);

    await _openCalendar(tester);

    expect(find.byKey(const ValueKey('actions.calendar')), findsOneWidget);
    expect(find.byType(ActionCard), findsNothing);
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('3 aksi'), findsOneWidget);
  });

  testWidgets('calendar shows Indonesian weekday order and event dots', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Sel'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Sen')).dx,
      lessThan(tester.getCenter(find.text('Sel')).dx),
    );

    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-08')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-15')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-05')),
      findsNothing,
    );
  });

  testWidgets('today is outlined before the user picks a day', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final today = find.byKey(const ValueKey('actions.calendar.day.2026-12-05'));
    expect(today, findsOneWidget);

    final decoration =
        tester
                .widget<Container>(
                  find
                      .descendant(of: today, matching: find.byType(Container))
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.border, isNotNull);
  });

  testWidgets('month arrows navigate and stop at the agenda bounds', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(find.byKey(const ValueKey('actions.calendar.next')));
    await tester.pumpAndSettle();
    expect(find.text('Januari 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2027-01-10')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('actions.calendar.next')),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('actions.calendar.previous')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('actions.calendar.previous')));
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('actions.calendar.previous')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('Hari ini returns to the current month', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(find.byKey(const ValueKey('actions.calendar.next')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('actions.calendar.today')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('actions.calendar.today')));
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('actions.calendar.today')), findsNothing);
  });

  testWidgets('a day sheet lists that day and an empty day says so', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('actions.dateSheet'));
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('8 Desember 2026')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('2 aksi')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Bersih Pantai Kuta')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Tanam Mangrove')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Terbuka')),
      findsNWidgets(2),
    );

    await tester.tap(find.byKey(const ValueKey('actions.dateSheet.close')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-05')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('actions.dateSheet.empty')),
      findsOneWidget,
    );
    expect(find.text('Tidak ada aksi pada tanggal ini.'), findsOneWidget);
  });

  testWidgets('an empty month explains itself inside the grid', (tester) async {
    await tester.pumpWidget(
      _page(
        items: [
          buildAction(
            id: 'a-dec',
            title: 'Aksi Desember',
            startsAt: DateTime(2026, 12, 8, 7),
            endsAt: DateTime(2026, 12, 8, 10),
          ),
          buildAction(
            id: 'a-feb',
            title: 'Aksi Februari',
            startsAt: DateTime(2027, 2, 10, 7),
            endsAt: DateTime(2027, 2, 10, 10),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(find.byKey(const ValueKey('actions.calendar.next')));
    await tester.pumpAndSettle();

    expect(find.text('Januari 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.emptyMonth')),
      findsOneWidget,
    );
    expect(find.text('Belum ada aksi pada bulan ini.'), findsOneWidget);
  });

  testWidgets('type filter narrows the grid and upcoming list', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final monthCount = find.byKey(
      const ValueKey('actions.calendar.monthCount'),
    );
    expect(tester.widget<Text>(monthCount).data, '3 aksi');
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-15')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a02')),
      findsOneWidget,
    );

    await tester.tap(find.text('Bersih Pantai'));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(monthCount).data, '1 aksi');
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-15')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a02')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a01')),
      findsOneWidget,
    );

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(monthCount).data, '3 aksi');
  });

  testWidgets('joined actions use the secondary dot and sheet label', (
    tester,
  ) async {
    await tester.pumpWidget(_page(joined: {'a01'}));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(
      find.byKey(const ValueKey('actions.calendar.legend')),
      findsOneWidget,
    );
    expect(find.text('Diikuti'), findsOneWidget);

    final joinedDot =
        tester
                .widget<Container>(
                  find.byKey(
                    const ValueKey('actions.calendar.dot.2026-12-08.0'),
                  ),
                )
                .decoration
            as BoxDecoration;
    final otherDot =
        tester
                .widget<Container>(
                  find.byKey(
                    const ValueKey('actions.calendar.dot.2026-12-08.1'),
                  ),
                )
                .decoration
            as BoxDecoration;
    expect(joinedDot.color, isNot(otherDot.color));

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('actions.dateSheet'));
    expect(
      find.descendant(of: sheet, matching: find.text('Terdaftar')),
      findsOneWidget,
    );
  });

  testWidgets('upcoming section previews the next three actions', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming')),
      findsOneWidget,
    );
    expect(find.text('Aksi terdekat'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a01')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a02')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a03')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a-jan')),
      findsNothing,
    );
  });

  testWidgets('upcoming section explains when nothing is scheduled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        items: [
          buildAction(
            id: 'a-past',
            title: 'Aksi lalu',
            startsAt: DateTime(2026, 11, 8, 7),
            endsAt: DateTime(2026, 11, 8, 10),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(
      find.byKey(const ValueKey('actions.calendar.upcomingEmpty')),
      findsOneWidget,
    );
    expect(find.text('Tidak ada aksi mendatang.'), findsOneWidget);
  });

  testWidgets('switching views keeps the calendar month', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(find.byKey(const ValueKey('actions.calendar.next')));
    await tester.pumpAndSettle();
    expect(find.text('Januari 2027'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('actions.view.list')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('actions.list')), findsOneWidget);
    expect(find.text('Januari 2027'), findsNothing);

    await _openCalendar(tester);
    expect(find.text('Januari 2027'), findsOneWidget);
  });

  testWidgets('calendar survives a 320dp phone at 2x text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _page(
        wrap: (page) => MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 700),
            textScaler: TextScaler.linear(2),
          ),
          child: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('actions.calendar')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('actions.dateSheet')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('actions.dateSheet.close')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('actions.calendar.next')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('actions.calendar.today')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('English locale localizes the calendar and sheet', (
    tester,
  ) async {
    await tester.pumpWidget(_page(locale: const Locale('en')));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('3 actions'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Upcoming actions'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-05')),
    );
    await tester.pumpAndSettle();

    expect(find.text('No actions on this date.'), findsOneWidget);
  });

  testWidgets('a sheet row opens the existing action detail route', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/actions',
      routes: [
        GoRoute(
          path: '/actions',
          builder: (context, state) => ActionsPage(
            repository: FakeActionRepository(_agendaItems()),
            participationStore: InMemoryActionParticipationStore(),
            now: () => _now,
          ),
        ),
        GoRoute(
          path: '/actions/:id',
          builder: (context, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('actions.dateSheet.action.a01')),
    );
    await tester.pumpAndSettle();

    expect(find.text('detail a01'), findsOneWidget);
  });

  testWidgets('an upcoming row opens the detail route', (tester) async {
    final router = GoRouter(
      initialLocation: '/actions',
      routes: [
        GoRoute(
          path: '/actions',
          builder: (context, state) => ActionsPage(
            repository: FakeActionRepository(_agendaItems()),
            participationStore: InMemoryActionParticipationStore(),
            now: () => _now,
          ),
        ),
        GoRoute(
          path: '/actions/:id',
          builder: (context, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final upcoming = find.byKey(
      const ValueKey('actions.calendar.upcoming.a03'),
    );
    await tester.ensureVisible(upcoming);
    await tester.pumpAndSettle();
    await tester.tap(upcoming);
    await tester.pumpAndSettle();

    expect(find.text('detail a03'), findsOneWidget);
  });
}
