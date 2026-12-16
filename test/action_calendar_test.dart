import 'package:blue_track/core/theme/app_colors.dart';
import 'package:blue_track/features/actions/data/action_participation_store.dart';
import 'package:blue_track/features/actions/domain/action_item.dart';
import 'package:blue_track/features/actions/presentation/actions_page.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_card.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:syncfusion_flutter_core/theme.dart';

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
  test('action type colors are distinct and use the revised palette', () {
    final colors = {
      for (final type in ActionType.values) type: actionTypeColor(type),
    };
    expect(colors.values.toSet(), hasLength(ActionType.values.length));
    expect(actionTypeColor(ActionType.beachCleanup), AppColors.oceanDeep);
    expect(actionTypeColor(ActionType.coralRestoration), AppColors.roseDeep);
    expect(actionTypeColor(ActionType.mangrovePlanting), AppColors.successDeep);
    expect(
      actionTypeColor(ActionType.wildlifeMonitoring),
      AppColors.violetDeep,
    );
    expect(actionTypeColor(ActionType.education), AppColors.warningDeep);
    expect(AppColors.coralDeep, isNot(AppColors.roseDeep));
  });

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

  testWidgets(
    'stacks one line per action and preserves late themes on busy days',
    (tester) async {
      await tester.pumpWidget(
        _page(
          joined: {'a01'},
          items: [
            ..._agendaItems(),
            for (var i = 0; i < 2; i++)
              buildAction(
                id: 'same$i',
                startsAt: DateTime(2026, 12, 20, 7 + i),
              ),
            for (var n = 3; n <= 5; n++)
              for (var i = 0; i < n; i++)
                buildAction(
                  id: 'day$n-$i',
                  startsAt: DateTime(2026, 12, 20 + n, 7 + i),
                ),
            for (var i = 0; i < 12; i++)
              buildAction(
                id: 'many$i',
                type: i == 11 ? ActionType.education : ActionType.values[i % 4],
                startsAt: DateTime(2026, 12, 27, 7 + i),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await _openCalendar(tester);
      void check(String day, List<String> ids, {bool more = false}) {
        final marker = find.byKey(
          ValueKey('actions.calendar.events.2026-12-$day'),
        );
        expect(
          find.descendant(of: marker, matching: find.byType(Text)),
          findsNothing,
        );
        expect(
          find.descendant(of: marker, matching: find.byIcon(Icons.more_horiz)),
          more ? findsOneWidget : findsNothing,
        );
        final lines = tester.widgetList<Container>(
          find.descendant(of: marker, matching: find.byType(Container)),
        );
        expect(
          lines.map((line) => line.key),
          ids.map((id) => ValueKey('actions.calendar.line.$id')),
        );
      }

      expect(
        find.bySemanticsLabel(
          RegExp(
            r'2 aksi.*Bersih Pantai.*Tanam Mangrove.*1 diikuti',
            caseSensitive: false,
          ),
        ),
        findsOneWidget,
      );
      check('08', ['a01', 'a02']);
      check('15', ['a03']);
      check('20', ['same0', 'same1']);
      for (var n = 3; n <= 5; n++) {
        check('${20 + n}', [for (var i = 0; i < n; i++) 'day$n-$i']);
      }
      check('27', ['many0', 'many1', 'many2', 'many3', 'many11'], more: true);
      expect(find.bySemanticsLabel(RegExp('12 aksi')), findsAtLeastNWidgets(1));
      final busy = find.byKey(
        const ValueKey('actions.calendar.day.2026-12-27'),
      );
      await tester.ensureVisible(busy);
      await tester.tap(busy);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('actions.dateSheet')),
          matching: find.text('12 aksi'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('actions.dateSheet.close')));
      await tester.pumpAndSettle();
      final denseHeight = tester.getSize(busy).height;
      final single = find.byKey(
        const ValueKey('actions.calendar.day.2026-12-15'),
      );
      expect(tester.getSize(single).height, denseHeight);
      await _tapCalendarArrow(tester, 'actions.calendar.filter.beach_cleanup');
      expect(tester.getSize(busy).height, denseHeight);
      expect(tester.getSize(single).height, denseHeight);
      check('08', ['a01']);
      check('20', ['same0', 'same1']);
      check('27', ['many0', 'many4', 'many8']);
    },
  );

  testWidgets(
    'dense days stack five full-width lines and an ellipsis at 320dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _page(
          joined: {'26-0'},
          items: [
            for (final day in [26, 27])
              for (var i = 0; i < 12; i++)
                buildAction(
                  id: '$day-$i',
                  type: day == 26
                      ? ActionType.values[i % ActionType.values.length]
                      : ActionType.beachCleanup,
                  startsAt: DateTime(2026, 12, day, 7 + i),
                ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await _openCalendar(tester);
      final todayCell = tester.getRect(
        find.byKey(const ValueKey('actions.calendar.day.2026-12-05')),
      );
      final todayCircle = tester.getRect(
        find.byKey(const ValueKey('actions.calendar.dayCircle.2026-12-05')),
      );
      expect(todayCircle.width, lessThanOrEqualTo(todayCell.width - 4));
      expect(todayCell.contains(todayCircle.topLeft), isTrue);
      expect(todayCell.contains(todayCircle.bottomRight), isTrue);
      for (final day in [26, 27]) {
        final cell = find.byKey(ValueKey('actions.calendar.day.2026-12-$day'));
        Rect bounds(Finder finder) =>
            tester.getRect(find.descendant(of: cell, matching: finder));
        expect(
          find.descendant(of: cell, matching: find.byType(Badge)),
          findsNothing,
        );
        var bottom = bounds(find.text('$day')).bottom;
        for (var i = 0; i < 5; i++) {
          final line = bounds(
            find.byKey(ValueKey('actions.calendar.line.$day-$i')),
          );
          expect(line.top, greaterThanOrEqualTo(bottom));
          expect(line.width, greaterThanOrEqualTo(30));
          bottom = line.bottom;
        }
        final more = bounds(find.byIcon(Icons.more_horiz));
        expect(more.top, greaterThanOrEqualTo(bottom));
        expect(more.bottom, lessThanOrEqualTo(tester.getRect(cell).bottom));
      }
    },
  );

  testWidgets('swiping a month updates the visible agenda', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);
    await tester.fling(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-10')),
      const Offset(-350, 0),
      1100,
    );
    await tester.pumpAndSettle();
    expect(find.text('Januari 2027'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.events.2027-01-10')),
      findsOneWidget,
    );
  });

  testWidgets('calendar shows Indonesian weekday order and event markers', (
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

  testWidgets('only today stays filled while the outline follows selection', (
    tester,
  ) async {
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
    expect(decoration.color, AppColors.oceanDeep);
    Finder outline(String day) =>
        find.byKey(ValueKey('actions.calendar.outline.2026-12-$day'));
    expect(outline('05'), findsNothing);
    final sfCalendar = tester.widget<SfCalendar>(find.byType(SfCalendar));
    expect(sfCalendar.todayHighlightColor, Colors.transparent);
    expect(sfCalendar.cellBorderColor, Colors.transparent);
    final selection = sfCalendar.selectionDecoration as BoxDecoration;
    expect(selection.border, isNull);
    expect(selection.color, isNull);
    final sfTheme = tester.widget<SfCalendarTheme>(
      find.ancestor(
        of: find.byType(SfCalendar),
        matching: find.byType(SfCalendarTheme),
      ),
    );
    expect(sfTheme.data.selectionBorderColor, AppColors.surface);
    final dayInkWell = tester.widget<InkWell>(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-06')),
    );
    expect(dayInkWell.hoverColor, Colors.transparent);
    expect(dayInkWell.focusColor, Colors.transparent);
    expect(
      dayInkWell.overlayColor?.resolve(const <WidgetState>{}),
      Colors.transparent,
    );
    Container cell(String day) => tester.widget<Container>(
      find.byKey(ValueKey('actions.calendar.cell.2026-12-$day')),
    );
    final original = cell('08').decoration;
    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-06')),
    );
    await tester.pumpAndSettle();
    expect(outline('06'), findsOneWidget);
    expect((cell('06').decoration as BoxDecoration).color, isNull);
    await tester.tap(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('actions.dateSheet.close')));
    await tester.pumpAndSettle();
    expect(outline('06'), findsNothing);
    expect(cell('08').decoration, original);
    final border =
        tester.widget<DecoratedBox>(outline('08')).decoration as BoxDecoration;
    expect(border.border, isNotNull);
    expect(border.color, isNull);
    expect(tester.widget<Container>(today).decoration, decoration);
    await _tapCalendarArrow(tester, 'actions.calendar.today');
    expect(outline('08'), findsNothing);
    expect(outline('05'), findsOneWidget);
    expect(tester.widget<Container>(today).decoration, decoration);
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

  testWidgets('month controls sit beside the month above the grid', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    final month = find.byKey(const ValueKey('actions.calendar.monthLabel'));
    final previous = find.byKey(const ValueKey('actions.calendar.previous'));
    await tester.ensureVisible(previous);
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(previous).dy,
      closeTo(tester.getCenter(month).dy, 1),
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
      final cellHeight = tester
          .getSize(
            find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
          )
          .height;

      // January 2027 starts on Friday and needs six Sunday-first rows.
      await _tapCalendarArrow(tester, 'actions.calendar.next');
      await tester.ensureVisible(previous);
      await tester.pumpAndSettle();

      expect(
        tester.getSize(card).height,
        moreOrLessEquals(decemberHeight + cellHeight, epsilon: 0.5),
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
      find.byKey(const ValueKey('actions.dateSheet.title.a02')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.dateSheet.type.a02')),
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
      find.descendant(of: legend, matching: find.text('Aksi lainnya')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: legend, matching: find.text('Ada yang diikuti')),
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

    await _tapCalendarArrow(tester, 'actions.calendar.filter.beach_cleanup');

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

    await _tapCalendarArrow(tester, 'actions.calendar.filter.all');

    expect(tester.widget<Text>(monthCount).data, '3 aksi bulan ini');
  });

  testWidgets('selected filter chip replaces its theme dot with a check', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    Finder chip(String id) =>
        find.byKey(ValueKey('actions.calendar.filter.$id'));
    Finder inChip(String id, IconData icon) =>
        find.descendant(of: chip(id), matching: find.byIcon(icon));

    expect(inChip('all', Icons.check), findsOneWidget);
    expect(inChip('beach_cleanup', Icons.circle), findsOneWidget);
    expect(inChip('beach_cleanup', Icons.check), findsNothing);

    await _tapCalendarArrow(tester, 'actions.calendar.filter.beach_cleanup');

    expect(inChip('all', Icons.check), findsNothing);
    expect(inChip('beach_cleanup', Icons.check), findsOneWidget);
    expect(inChip('beach_cleanup', Icons.circle), findsNothing);
    expect(inChip('mangrove_planting', Icons.circle), findsOneWidget);

    await _tapCalendarArrow(tester, 'actions.calendar.filter.beach_cleanup');

    expect(inChip('all', Icons.check), findsOneWidget);
    expect(inChip('beach_cleanup', Icons.check), findsNothing);
    expect(inChip('beach_cleanup', Icons.circle), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.monthCount')),
          )
          .data,
      '3 aksi bulan ini',
    );
  });

  testWidgets('joined actions get a check marker and a sheet joined icon', (
    tester,
  ) async {
    await tester.pumpWidget(_page(joined: {'a01'}));
    await tester.pumpAndSettle();
    await _openCalendar(tester);

    expect(
      find.byKey(const ValueKey('actions.calendar.legend')),
      findsOneWidget,
    );
    expect(find.text('Ada yang diikuti'), findsOneWidget);

    final marker = tester.widget<Icon>(
      find.byKey(const ValueKey('actions.calendar.joinedMarker.2026-12-08')),
    );
    expect(marker.icon, Icons.check_circle);
    expect(marker.color, AppColors.coralDeep);
    final check = tester.getCenter(find.byWidget(marker));
    final day = tester.getCenter(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
    );
    expect(check.dx, greaterThan(day.dx));
    expect(check.dy, lessThan(day.dy));
    final cellRect = tester.getRect(
      find.byKey(const ValueKey('actions.calendar.cell.2026-12-08')),
    );
    final checkRect = tester.getRect(find.byWidget(marker));
    expect(cellRect.contains(checkRect.topLeft), isTrue);
    expect(cellRect.contains(checkRect.bottomRight), isTrue);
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
      find.descendant(
        of: sheet,
        matching: find.byKey(const ValueKey('actions.dateSheet.joined.a01')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.byKey(const ValueKey('actions.dateSheet.joined.a02')),
      ),
      findsNothing,
    );
    final sheetType = tester.widget<Text>(
      find.byKey(const ValueKey('actions.dateSheet.type.a01')),
    );
    expect(sheetType.data, 'Bersih Pantai');
    expect(sheetType.style?.color, AppColors.oceanDeep);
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
    expect(find.text('Ada yang diikuti'), findsOneWidget);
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
    final joined = find.byKey(
      const ValueKey('actions.calendar.upcoming.joined.a01'),
    );
    expect(joined, findsOneWidget);
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.joined.a02')),
      findsNothing,
    );
    final cardRect = tester.getRect(card);
    final joinedRect = tester.getRect(joined);
    expect(cardRect.contains(joinedRect.topLeft), isTrue);
    expect(cardRect.contains(joinedRect.bottomRight), isTrue);
    expect(
      joinedRect.bottom,
      lessThanOrEqualTo(
        tester
            .getRect(
              find.byKey(const ValueKey('actions.calendar.upcoming.type.a01')),
            )
            .top,
      ),
    );
    final beachType = tester.widget<Text>(
      find.byKey(const ValueKey('actions.calendar.upcoming.type.a01')),
    );
    expect(beachType.data, 'Bersih Pantai');
    expect(beachType.style?.color, AppColors.oceanDeep);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('actions.calendar.upcoming.type.a02')),
          )
          .data,
      'Tanam Mangrove',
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
    expect(find.text('0 aksi'), findsNothing);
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
        joined: {'a01'},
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
      find.byKey(const ValueKey('actions.calendar.upcoming.type.a01')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('actions.calendar.upcoming.joined.a01')),
      findsOneWidget,
    );
    final dateTile = find.byKey(
      const ValueKey('actions.calendar.upcoming.date.a01'),
    );
    final cardRect = tester.getRect(
      find.byKey(const ValueKey('actions.calendar.upcoming.a01')),
    );
    final tileRect = tester.getRect(dateTile);
    expect(tileRect.width, 48);
    expect(tileRect.height, greaterThanOrEqualTo(56));
    expect(tileRect.top, moreOrLessEquals(cardRect.top + 12, epsilon: 0.5));
    expect(
      tileRect.bottom,
      moreOrLessEquals(cardRect.bottom - 12, epsilon: 0.5),
    );
    for (final label in ['8', 'DES']) {
      final labelRect = tester.getRect(
        find.descendant(of: dateTile, matching: find.text(label)),
      );
      expect(labelRect.left, greaterThanOrEqualTo(tileRect.left));
      expect(labelRect.right, lessThanOrEqualTo(tileRect.right));
      expect(labelRect.top, greaterThanOrEqualTo(tileRect.top));
      expect(labelRect.bottom, lessThanOrEqualTo(tileRect.bottom));
    }
    expect(
      find.byKey(const ValueKey('actions.calendar.day.2026-12-08')),
      findsOneWidget,
    );
    final joinedMarker = find.byKey(
      const ValueKey('actions.calendar.joinedMarker.2026-12-08'),
    );
    final dayCircle = find.byKey(
      const ValueKey('actions.calendar.dayCircle.2026-12-08'),
    );
    expect(joinedMarker, findsOneWidget);
    expect(
      tester.getRect(joinedMarker).overlaps(tester.getRect(dayCircle)),
      isFalse,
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
    expect(find.text('Joined at least one'), findsOneWidget);
    expect(find.text('One line per action, colored by theme'), findsOneWidget);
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
