import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/filter_chip_row.dart';
import '../../domain/action_item.dart';
import 'action_agenda_row.dart';
import 'action_calendar_math.dart';
import 'action_date_sheet.dart';

/// Month calendar for the Action Agenda.
///
/// The calendar is a rendering of the same agenda list, not a separate data
/// source: it owns only the visible month and the selected day. Tapping a day
/// opens [showActionDateSheet]; when the sheet reports an action, the callback
/// lets the page push the existing detail route.
class ActionCalendar extends StatefulWidget {
  const ActionCalendar({
    super.key,
    required this.items,
    required this.now,
    required this.onActionSelected,
    this.joinedIds = const <String>{},
  });

  final List<ActionItem> items;
  final DateTime now;
  final ValueChanged<String> onActionSelected;

  /// Actions the user already joined, used for the secondary dot colour and
  /// the "Terdaftar" line in the day sheet.
  final Set<String> joinedIds;

  @override
  State<ActionCalendar> createState() => _ActionCalendarState();
}

class _ActionCalendarState extends State<ActionCalendar> {
  late DateTime _visibleMonth;
  DateTime? _selectedDay;
  ActionType? _typeFilter;

  @override
  void initState() {
    super.initState();
    _visibleMonth = initialCalendarMonth(now: widget.now, items: widget.items);
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final localizations = MaterialLocalizations.of(context);
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final earliest = earliestCalendarMonth(
      now: widget.now,
      items: widget.items,
    );
    final latest = latestCalendarMonth(now: widget.now, items: widget.items);
    final canGoPrevious = _visibleMonth.isAfter(earliest);
    final canGoNext = _visibleMonth.isBefore(latest);

    // Filtering only changes what the calendar renders; the month bounds stay
    // tied to the full agenda so navigation never jumps around.
    final filteredItems = _typeFilter == null
        ? widget.items
        : widget.items
              .where((item) => item.type == _typeFilter)
              .toList(growable: false);
    final monthItems = actionsInMonth(filteredItems, _visibleMonth);
    final upcoming =
        filteredItems
            .where((item) => !item.hasEndedAt(widget.now))
            .toList(growable: false)
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final filterTypes = ActionType.values
        .where((type) => widget.items.any((item) => item.type == type))
        .toList(growable: false);
    final slots = calendarGrid(
      _visibleMonth,
      leadingBlanks: DateUtils.firstDayOffset(
        _visibleMonth.year,
        _visibleMonth.month,
        localizations,
      ),
    );
    final firstDayOfWeek = localizations.firstDayOfWeekIndex;
    final weekdayLabels = List<String>.generate(7, (index) {
      // 1 Nov 2026 is a Sunday, so day 1 + weekday index is the reference date
      // for any locale's first day of week.
      final weekday = (firstDayOfWeek + index) % 7;
      return Formatters.weekdayShort(
        DateTime(2026, 11, 1 + weekday),
        languageCode,
      );
    });
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cellHeight = (44.0 * textScale).clamp(44.0, 64.0).toDouble();
    final isCurrentMonth = DateUtils.isSameMonth(
      _visibleMonth,
      monthOf(widget.now),
    );

    return SingleChildScrollView(
      key: const ValueKey('actions.calendar'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _filterRail(context, filterTypes),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                color: scheme.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            key: const ValueKey('actions.calendar.previous'),
                            tooltip: context.tr(
                              'action.calendar.previousMonth',
                            ),
                            onPressed: canGoPrevious
                                ? () => _changeMonth(-1)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  Formatters.monthYear(
                                    _visibleMonth,
                                    languageCode,
                                  ),
                                  key: const ValueKey(
                                    'actions.calendar.monthLabel',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  actionCountLabel(context, monthItems.length),
                                  key: const ValueKey(
                                    'actions.calendar.monthCount',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('actions.calendar.next'),
                            tooltip: context.tr('action.calendar.nextMonth'),
                            onPressed: canGoNext ? () => _changeMonth(1) : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      if (!isCurrentMonth)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: TextButton.icon(
                              key: const ValueKey('actions.calendar.today'),
                              onPressed: _goToToday,
                              icon: const Icon(Icons.today_outlined, size: 18),
                              label: Text(context.tr('action.calendar.today')),
                              style: TextButton.styleFrom(
                                foregroundColor: scheme.onPrimaryContainer,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 28,
                        child: Row(
                          children: [
                            for (final label in weekdayLabels)
                              Expanded(
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      label,
                                      style: textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Column(
                        children: [
                          for (var row = 0; row < slots.length ~/ 7; row++)
                            SizedBox(
                              height: cellHeight,
                              child: Row(
                                children: [
                                  for (var column = 0; column < 7; column++)
                                    Expanded(
                                      child: _dayCell(
                                        context,
                                        slots[row * 7 + column],
                                        languageCode,
                                        filteredItems,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (monthItems.isEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          context.tr('action.calendar.emptyMonth'),
                          key: const ValueKey('actions.calendar.emptyMonth'),
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (monthItems.isNotEmpty) _legend(context, monthItems),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _upcomingSection(context, upcoming, languageCode),
            ],
          ),
        ),
      ),
    );
  }

  /// Type rail above the grid. It narrows the calendar and the upcoming list
  /// without touching navigation bounds or the default list view.
  Widget _filterRail(BuildContext context, List<ActionType> types) {
    if (types.length < 2) return const SizedBox.shrink();
    return FilterChipRow(
      key: const ValueKey('actions.calendar.filters'),
      options: [
        ChipOption(id: 'all', label: context.tr('action.calendar.filterAll')),
        for (final type in types)
          ChipOption(id: type.id, label: context.tr('action.type.${type.id}')),
      ],
      selectedId: _typeFilter?.id ?? 'all',
      onSelected: (id) {
        setState(() {
          _typeFilter = id == 'all' ? null : ActionType.fromId(id);
          _selectedDay = null;
        });
      },
      padding: EdgeInsets.zero,
    );
  }

  /// Explains the two dot colours, shown only when the visible month contains
  /// an action the user joined.
  Widget _legend(BuildContext context, List<ActionItem> monthItems) {
    final hasJoined = monthItems.any(
      (item) => widget.joinedIds.contains(item.id),
    );
    if (!hasJoined) return const SizedBox.shrink();

    final scheme = context.colorScheme;
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: scheme.onSurfaceVariant);

    return Padding(
      key: const ValueKey('actions.calendar.legend'),
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          _LegendItem(
            color: scheme.primary,
            label: context.tr('action.calendar.legendAction'),
            style: style,
          ),
          _LegendItem(
            color: scheme.tertiary,
            label: context.tr('action.calendar.legendJoined'),
            style: style,
          ),
        ],
      ),
    );
  }

  /// Next actions after the calendar, so an empty month still leads somewhere
  /// useful and the calendar view is not just a grid.
  Widget _upcomingSection(
    BuildContext context,
    List<ActionItem> upcoming,
    String languageCode,
  ) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey('actions.calendar.upcoming'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                context.tr('action.calendar.upcoming'),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              actionCountLabel(context, upcoming.length),
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              context.tr('action.calendar.upcomingEmpty'),
              key: const ValueKey('actions.calendar.upcomingEmpty'),
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final item in upcoming.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                margin: EdgeInsets.zero,
                color: scheme.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ActionAgendaRow(
                    key: ValueKey('actions.calendar.upcoming.${item.id}'),
                    item: item,
                    now: widget.now,
                    languageCode: languageCode,
                    registered: widget.joinedIds.contains(item.id),
                    onTap: () => widget.onActionSelected(item.id),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _dayCell(
    BuildContext context,
    DateTime? day,
    String languageCode,
    List<ActionItem> items,
  ) {
    if (day == null) return const SizedBox.shrink();

    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final dayActions = actionsOnDay(items, day);
    final hasActions = dayActions.isNotEmpty;
    final isToday = DateUtils.isSameDay(day, widget.now);
    final selected =
        _selectedDay != null && DateUtils.isSameDay(day, _selectedDay);
    final countLabel = hasActions
        ? actionCountLabel(context, dayActions.length)
        : context.tr('action.calendar.empty');

    return Semantics(
      button: true,
      selected: selected,
      label: '${Formatters.date(day, languageCode)}. $countLabel',
      onTap: () => _selectDay(day),
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey('actions.calendar.day.${_dateKey(day)}'),
          onTap: () => _selectDay(day),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? scheme.primary : null,
                border: !selected && isToday
                    ? Border.all(color: scheme.primary, width: 1.5)
                    : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1,
                        fontWeight: selected || isToday || hasActions
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? scheme.onPrimary : scheme.onSurface,
                      ),
                    ),
                    if (hasActions) ...[
                      const SizedBox(height: 3),
                      Row(
                        key: ValueKey(
                          'actions.calendar.events.${_dateKey(day)}',
                        ),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (
                            var i = 0;
                            i < dayActions.length.clamp(0, 3);
                            i++
                          )
                            Container(
                              key: ValueKey(
                                'actions.calendar.dot.${_dateKey(day)}.$i',
                              ),
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? scheme.onPrimary
                                    : widget.joinedIds.contains(
                                        dayActions[i].id,
                                      )
                                    ? scheme.tertiary
                                    : scheme.primary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDay(DateTime day) async {
    final filteredItems = _typeFilter == null
        ? widget.items
        : widget.items
              .where((item) => item.type == _typeFilter)
              .toList(growable: false);
    final dayItems = actionsOnDay(filteredItems, day);
    setState(() => _selectedDay = day);

    final actionId = await showActionDateSheet(
      context,
      day: day,
      items: dayItems,
      now: widget.now,
      joinedIds: widget.joinedIds,
    );
    if (!mounted) return;

    setState(() => _selectedDay = null);
    if (actionId != null) widget.onActionSelected(actionId);
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateUtils.addMonthsToMonthDate(_visibleMonth, delta);
      _selectedDay = null;
    });
  }

  void _goToToday() {
    setState(() {
      _visibleMonth = monthOf(widget.now);
      _selectedDay = null;
    });
  }

  String _dateKey(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final dayOfMonth = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$dayOfMonth';
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.style,
  });

  final Color color;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}
