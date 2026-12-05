import 'package:flutter/material.dart';

import '../../domain/action_item.dart';

/// First day of [date]'s month at midnight.
DateTime monthOf(DateTime date) => DateTime(date.year, date.month);

/// Grid slots for [month], padded with `null` to complete the final week.
///
/// [leadingBlanks] is the number of empty slots before day 1, normally
/// `DateUtils.firstDayOffset(month.year, month.month, localizations)`.
List<DateTime?> calendarGrid(DateTime month, {required int leadingBlanks}) {
  final first = monthOf(month);
  final days = DateUtils.getDaysInMonth(first.year, first.month);
  final slots = <DateTime?>[
    for (var i = 0; i < leadingBlanks; i++) null,
    for (var day = 1; day <= days; day++)
      DateTime(first.year, first.month, day),
  ];
  while (slots.length % 7 != 0) {
    slots.add(null);
  }
  return List<DateTime?>.unmodifiable(slots);
}

/// Every action that starts on [day], ordered by start time.
List<ActionItem> actionsOnDay(List<ActionItem> items, DateTime day) {
  final matches =
      items
          .where((item) => DateUtils.isSameDay(item.startsAt, day))
          .toList(growable: false)
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  return matches;
}

/// Every action in [month], regardless of day.
List<ActionItem> actionsInMonth(List<ActionItem> items, DateTime month) {
  return items
      .where((item) => DateUtils.isSameMonth(item.startsAt, month))
      .toList(growable: false);
}

/// Whether [month] contains at least one action.
bool hasActionsInMonth(List<ActionItem> items, DateTime month) =>
    items.any((item) => DateUtils.isSameMonth(item.startsAt, month));

/// Month shown when the calendar first opens.
///
/// The current month wins when it has actions; otherwise the calendar opens on
/// the nearest future month with actions so an upcoming agenda is never hidden
/// behind an empty month.
DateTime initialCalendarMonth({
  required DateTime now,
  required List<ActionItem> items,
}) {
  final current = monthOf(now);
  if (hasActionsInMonth(items, current)) return current;

  final upcoming =
      items
          .map((item) => monthOf(item.startsAt))
          .where((month) => month.isAfter(current))
          .toList(growable: false)
        ..sort();
  return upcoming.isEmpty ? current : upcoming.first;
}

/// Earliest month the calendar may navigate to.
///
/// The current month is always included so "Hari ini" remains reachable even
/// when every action is in the past.
DateTime earliestCalendarMonth({
  required DateTime now,
  required List<ActionItem> items,
}) {
  final current = monthOf(now);
  if (items.isEmpty) return current;

  final earliest = items
      .map((item) => monthOf(item.startsAt))
      .reduce((a, b) => a.isBefore(b) ? a : b);
  return earliest.isBefore(current) ? earliest : current;
}

/// Latest month the calendar may navigate to, current month included.
DateTime latestCalendarMonth({
  required DateTime now,
  required List<ActionItem> items,
}) {
  final current = monthOf(now);
  if (items.isEmpty) return current;

  final latest = items
      .map((item) => monthOf(item.startsAt))
      .reduce((a, b) => a.isAfter(b) ? a : b);
  return latest.isAfter(current) ? latest : current;
}
