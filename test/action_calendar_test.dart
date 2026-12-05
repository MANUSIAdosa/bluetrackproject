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

Future<void> _tapCalendarArrow(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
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
    expect(find.text('3 aksi bulan ini'), findsOneWidget);
  });

  testWidgets('calendar shows Indonesian weekday order and event dots', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.weekday.0')),
          )
          .data,
      'Min',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.weekday.1')),
          )
          .data,
      'Sen',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.weekday.4')),
          )
          .data,
      'Kam',
    );
    expect(
      tester
          .getCenter(find.byKey(const ValueKey('actions.calendar.weekday.1')))
          .dx,
      lessThan(
        tester
            .getCenter(find.byKey(const ValueKey('actions.calendar.weekday.2')))
            .dx,
      ),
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

    final today = find.byKey(
      const ValueKey('actions.calendar.dayCircle.2026-12-05'),
    );
    expect(today, findsOneWidget);

    final decoration =
        tester.widget<Container>(today).decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.border, isNotNull);
  });

  testWidgets('month arrows navigate and stop at the agenda bounds', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await _tapCalendarArrow(tester, 'actions.calendar.next');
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

    await _tapCalendarArrow(tester, 'actions.calendar.previous');
    await _tapCalendarArrow(tester, 'actions.calendar.previous');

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

  testWidgets('month picker jumps directly to another month', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.monthPicker')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Januari 2027'));
    await tester.pumpAndSettle();

    expect(find.text('Januari 2027'), findsOneWidget);
  });

  testWidgets('month controls sit directly under the last date row', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final lastDay = find.byKey(
      const ValueKey('actions.calendar.day.2026-12-31'),
    );
    final previous = find.byKey(const ValueKey('actions.calendar.previous'));
    await tester.ensureVisible(previous);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(previous).top - tester.getRect(lastDay).bottom,
      lessThan(24),
    );
  });

  testWidgets(
    'month controls keep their position across five- and six-week months',
    (tester) async {
      await tester.pumpWidget(_page());
      await tester.pumpAndSettle();
      await _openCalendar(tester);

      final card = find.byKey(const ValueKey('actions.calendar.card'));
      final previous = find.byKey(const ValueKey('actions.calendar.previous'));
      await tester.ensureVisible(previous);
      await tester.pumpAndSettle();
      final decemberHeight = tester.getSize(card).height;
      final decemberTop =
          tester.getRect(previous).top - tester.getRect(card).top;

      // November 2026 needs six week rows; December needs five.
      await _tapCalendarArrow(tester, 'actions.calendar.previous');
      await tester.ensureVisible(previous);
      await tester.pumpAndSettle();

      expect(
        tester.getSize(card).height,
        moreOrLessEquals(decemberHeight, epsilon: 0.5),
      );
      expect(
        tester.getRect(previous).top - tester.getRect(card).top,
        moreOrLessEquals(decemberTop, epsilon: 0.5),
      );
    },
  );

  testWidgets('day sheet rows keep the same height when one is registered', (
    tester,
  ) async {
    await tester.pumpWidget(_page(joined: {'a01'}));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();

    final registered = find.byKey(
      const ValueKey('actions.dateSheet.action.a01'),
    );
    final unregistered = find.byKey(
      const ValueKey('actions.dateSheet.action.a02'),
    );
    expect(
      tester.getSize(registered).height,
      moreOrLessEquals(tester.getSize(unregistered).height, epsilon: 0.5),
    );
  });

  testWidgets('Hari ini returns to the current month', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await _tapCalendarArrow(tester, 'actions.calendar.next');
    final today = find.byKey(const ValueKey('actions.calendar.today'));
    expect(today, findsOneWidget);
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    await tester.tap(today);
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(tester.widget<IconButton>(today).onPressed, isNotNull);
    final selectedToday =
        tester
                .widget<Container>(
                  find.byKey(
                    const ValueKey('actions.calendar.dayCircle.2026-12-05'),
                  ),
                )
                .decoration
            as BoxDecoration;
    expect(selectedToday.color, isNotNull);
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

    expect(find.byKey(const ValueKey('actions.dateSheet')), findsNothing);
    expect(
      find.byKey(const ValueKey('actions.calendar.emptyDayNotice')),
      findsNothing,
    );
    final legend = find.byKey(const ValueKey('actions.calendar.legend'));
    expect(legend, findsOneWidget);
    expect(
      find.descendant(of: legend, matching: find.text('Aksi')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: legend, matching: find.text('Diikuti')),
      findsOneWidget,
    );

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

    await _tapCalendarArrow(tester, 'actions.calendar.next');

    expect(find.text('Januari 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.emptyMonth')),
      findsOneWidget,
    );
    expect(find.text('Belum ada aksi pada bulan ini.'), findsOneWidget);
  });

  testWidgets('view switch scrolls with the content, not pinned above it', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('actions.view.list'));
    expect(
      find.ancestor(of: toggle, matching: find.byType(ListView)),
      findsOneWidget,
    );
    final listTop = tester.getTopLeft(toggle).dy;

    await _openCalendar(tester);

    final calendarToggle = find.byKey(const ValueKey('actions.view.calendar'));
    expect(
      find.ancestor(
        of: calendarToggle,
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(calendarToggle).dy,
      moreOrLessEquals(listTop, epsilon: 0.5),
    );
  });

  testWidgets('type filter narrows the grid and upcoming list', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final monthCount = find.byKey(
      const ValueKey('actions.calendar.monthCount'),
    );
    expect(tester.widget<Text>(monthCount).data, '3 aksi bulan ini');
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-15')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a02')),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Bersih Pantai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bersih Pantai'));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(monthCount).data, '1 aksi bulan ini');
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

    await tester.ensureVisible(find.text('Semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(monthCount).data, '3 aksi bulan ini');
  });

  testWidgets('joined actions get a check marker and a sheet label', (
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

    final marker = tester.widget<Icon>(
      find.byKey(const ValueKey('actions.calendar.joinedMarker.2026-12-08')),
    );
    expect(marker.icon, Icons.check_circle);
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2026-12-08')),
      findsOneWidget,
    );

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

  testWidgets('joined legend stays visible in another month', (tester) async {
    await tester.pumpWidget(_page(joined: {'a01'}));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    await _tapCalendarArrow(tester, 'actions.calendar.next');

    expect(find.text('Januari 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.legend')),
      findsOneWidget,
    );
    expect(find.text('Diikuti'), findsOneWidget);
  });

  testWidgets('upcoming section previews the next actions', (tester) async {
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
      findsOneWidget,
    );
  });

  testWidgets('upcoming cards lead with the date and stay compact', (
    tester,
  ) async {
    await tester.pumpWidget(_page(joined: {'a01'}));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final card = find.byKey(const ValueKey('actions.calendar.upcoming.a01'));
    expect(find.descendant(of: card, matching: find.text('8')), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('DES')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Terdaftar')),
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

    await _tapCalendarArrow(tester, 'actions.calendar.next');
    expect(find.text('Januari 2027'), findsOneWidget);

    final listToggle = find.byKey(const ValueKey('actions.view.list'));
    await tester.ensureVisible(listToggle);
    await tester.pumpAndSettle();
    await tester.tap(listToggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('actions.list')), findsOneWidget);
    expect(find.text('Januari 2027'), findsNothing);

    await _openCalendar(tester);
    expect(find.text('Januari 2027'), findsOneWidget);
  });

  testWidgets('day cells use the full width at 320dp', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final day = find.byKey(const ValueKey('actions.calendar.day.2026-12-08'));
    final size = tester.getSize(day);
    // Seven 48dp columns need 336dp. A 320dp phone cannot provide that
    // without hiding Saturday, so use the full card width and keep every
    // weekday visible.
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(48));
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

    final day8 = find.byKey(const ValueKey('actions.calendar.day.2026-12-08'));
    await tester.ensureVisible(day8);
    await tester.pumpAndSettle();
    await tester.tap(day8);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('actions.dateSheet')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('actions.dateSheet.close')));
    await tester.pumpAndSettle();

    final next = find.byKey(const ValueKey('actions.calendar.next'));
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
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
    expect(find.text('3 actions this month'), findsOneWidget);
    expect(find.text('Action agenda'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.headerDate')),
          )
          .data,
      'Sat, 5 Dec',
    );
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Upcoming actions'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-05')),
    );
    await tester.pumpAndSettle();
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
