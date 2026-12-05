import 'package:blue_track/core/utils/formatters.dart';
import 'package:blue_track/features/actions/presentation/widgets/action_calendar_math.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/action_fixtures.dart';

void main() {
  group('calendarGrid', () {
    test('pads a month to six fixed week rows', () {
      final mondayFirst = calendarGrid(DateTime(2026, 12), leadingBlanks: 1);
      final sundayFirst = calendarGrid(DateTime(2026, 12), leadingBlanks: 2);

      expect(mondayFirst, hasLength(42));
      expect(sundayFirst, hasLength(42));
      expect(mondayFirst.take(1), everyElement(isNull));
      expect(mondayFirst[1], DateTime(2026, 12, 1));
      expect(mondayFirst[31], DateTime(2026, 12, 31));
      expect(sundayFirst.take(2), everyElement(isNull));
      expect(sundayFirst[2], DateTime(2026, 12, 1));
    });

    test('handles 28, 30 and 31 day months plus leap February', () {
      expect(calendarGrid(DateTime(2026, 2), leadingBlanks: 0), hasLength(42));
      expect(calendarGrid(DateTime(2026, 4), leadingBlanks: 3), hasLength(42));
      expect(calendarGrid(DateTime(2026, 1), leadingBlanks: 0), hasLength(42));

      final leapFebruary = calendarGrid(DateTime(2028, 2), leadingBlanks: 2);
      expect(leapFebruary, hasLength(42));
      expect(leapFebruary, contains(DateTime(2028, 2, 29)));
    });
  });

  group('actionsOnDay', () {
    test('matches only the start date and sorts by start time', () {
      final late = buildAction(id: 'a02', startsAt: DateTime(2026, 12, 8, 10));
      final early = buildAction(id: 'a01', startsAt: DateTime(2026, 12, 8, 7));
      final otherDay = buildAction(
        id: 'a03',
        startsAt: DateTime(2026, 12, 9, 7),
      );

      final result = actionsOnDay([
        late,
        otherDay,
        early,
      ], DateTime(2026, 12, 8));

      expect(result.map((item) => item.id), ['a01', 'a02']);
    });
  });

  group('month selection', () {
    final now = DateTime(2026, 12, 5, 9);

    test('opens on the current month when it has actions', () {
      final items = [
        buildAction(startsAt: DateTime(2026, 12, 8, 7)),
        buildAction(startsAt: DateTime(2027)),
      ];

      expect(initialCalendarMonth(now: now, items: items), DateTime(2026, 12));
    });

    test('opens on the nearest future month when this month is empty', () {
      final items = [
        buildAction(startsAt: DateTime(2027, 2, 2)),
        buildAction(startsAt: DateTime(2027, 1, 9)),
      ];

      expect(initialCalendarMonth(now: now, items: items), DateTime(2027));
    });

    test('falls back to the current month when everything is past', () {
      final items = [buildAction(startsAt: DateTime(2026, 10))];

      expect(initialCalendarMonth(now: now, items: items), DateTime(2026, 12));
    });

    test('falls back to the current month for an empty list', () {
      expect(
        initialCalendarMonth(now: now, items: const []),
        DateTime(2026, 12),
      );
    });

    test('bounds keep one previous month through the latest action month', () {
      final items = [
        buildAction(startsAt: DateTime(2026, 10, 8)),
        buildAction(startsAt: DateTime(2027, 2, 2)),
      ];

      expect(earliestCalendarMonth(now: now), DateTime(2026, 11));
      expect(latestCalendarMonth(now: now, items: items), DateTime(2027, 2));
    });

    test('bounds keep the current month reachable for past-only actions', () {
      final items = [buildAction(startsAt: DateTime(2026, 10))];

      expect(earliestCalendarMonth(now: now), DateTime(2026, 11));
      expect(latestCalendarMonth(now: now, items: items), DateTime(2026, 12));
    });
  });

  group('Formatters', () {
    test('formats month headings in Indonesian and English', () {
      final date = DateTime(2026, 12);

      expect(Formatters.monthYear(date, 'id'), 'Desember 2026');
      expect(Formatters.monthYear(date, 'en'), 'December 2026');
      expect(Formatters.monthShort(date, 'id'), 'Des');
      expect(Formatters.monthShort(date, 'en'), 'Dec');
    });

    test('formats short weekdays in Indonesian and English', () {
      final monday = DateTime(2026, 11, 2);

      expect(Formatters.weekdayShort(monday, 'id'), 'Sen');
      expect(Formatters.weekdayShort(monday, 'en'), 'Mon');
    });
  });
}
