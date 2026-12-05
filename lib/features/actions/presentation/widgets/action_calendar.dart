import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/action_item.dart';
import 'action_calendar_math.dart';
import 'action_date_sheet.dart';
import 'action_status_chip.dart';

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
    this.header,
  });

  final List<ActionItem> items;
  final DateTime now;
  final ValueChanged<String> onActionSelected;

  /// Optional content that scrolls with the calendar, used for the
  /// Daftar/Kalender switch so it is not pinned above the viewport.
  final Widget? header;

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
  final MenuController _monthMenuController = MenuController();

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

    final earliest = earliestCalendarMonth(now: widget.now);
    final latest = latestCalendarMonth(now: widget.now, items: widget.items);
    final canGoPrevious = _visibleMonth.isAfter(earliest);
    final canGoNext = _visibleMonth.isBefore(latest);
    final monthOptions = <DateTime>[
      for (
        var month = earliest;
        !month.isAfter(latest);
        month = DateUtils.addMonthsToMonthDate(month, 1)
      )
        month,
    ];
    bool isVisibleMonth(DateTime month) =>
        month.year == _visibleMonth.year && month.month == _visibleMonth.month;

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
    final weekRows = _visibleWeekRows(slots);
    final firstDayOfWeek = localizations.firstDayOfWeekIndex;
    final weekdayLabels = List<String>.generate(7, (index) {
      // Three-letter labels keep Senin/Selasa/Sabtu unambiguous.
      final weekday = (firstDayOfWeek + index) % 7;
      return Formatters.weekdayShort(
        DateTime(2026, 11, 1 + weekday),
        languageCode,
      );
    });
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // Keep a fixed six-week block so the month controls never jump when the
    // next month needs one more week. Shorter months stretch their rows to
    // fill that block instead of leaving a blank week above the controls.
    final baseCellHeight = (48.0 * textScale).clamp(48.0, 64.0).toDouble();
    final gridHeight = baseCellHeight * 6;
    final cellHeight = gridHeight / weekRows;
    final headerDate = _selectedDay ?? widget.now;
    final headerDateLabel =
        '${Formatters.weekdayShort(headerDate, languageCode)}, '
        '${headerDate.day} ${Formatters.monthShort(headerDate, languageCode)}';

    final horizontalPadding = MediaQuery.sizeOf(context).width < 360
        ? 4.0
        : 12.0;

    return SingleChildScrollView(
      key: const ValueKey('actions.calendar'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        12,
        horizontalPadding,
        16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.header != null) ...[
                widget.header!,
                const SizedBox(height: 12),
              ],
              Card(
                key: const ValueKey('actions.calendar.card'),
                margin: EdgeInsets.zero,
                color: scheme.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('action.calendar.agenda'),
                              style: textTheme.labelLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              headerDateLabel,
                              key: const ValueKey(
                                'actions.calendar.headerDate',
                              ),
                              style: textTheme.headlineLarge?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              monthItems.length == 1
                                  ? context.tr(
                                      'action.calendar.monthSummaryOne',
                                    )
                                  : context.tr('action.calendar.monthSummary', {
                                      'n': '${monthItems.length}',
                                    }),
                              key: const ValueKey(
                                'actions.calendar.monthCount',
                              ),
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    MenuAnchor(
                                      key: const ValueKey(
                                        'actions.calendar.monthPicker',
                                      ),
                                      controller: _monthMenuController,
                                      alignmentOffset: const Offset(0, 4),
                                      style: MenuStyle(
                                        backgroundColor:
                                            WidgetStatePropertyAll<Color?>(
                                              scheme.surfaceContainerLow,
                                            ),
                                        surfaceTintColor:
                                            WidgetStatePropertyAll<Color?>(
                                              Colors.transparent,
                                            ),
                                        elevation:
                                            WidgetStatePropertyAll<double?>(3),
                                        shadowColor:
                                            WidgetStatePropertyAll<Color?>(
                                              Colors.black.withValues(
                                                alpha: 0.16,
                                              ),
                                            ),
                                        minimumSize:
                                            WidgetStatePropertyAll<Size?>(
                                              const Size(240, 0),
                                            ),
                                        side:
                                            WidgetStatePropertyAll<BorderSide?>(
                                              BorderSide.none,
                                            ),
                                        shape:
                                            WidgetStatePropertyAll<
                                              OutlinedBorder?
                                            >(
                                              RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                        padding:
                                            WidgetStatePropertyAll<
                                              EdgeInsetsGeometry?
                                            >(
                                              const EdgeInsets.symmetric(
                                                vertical: 8,
                                              ),
                                            ),
                                      ),
                                      menuChildren: [
                                        for (final month in monthOptions)
                                          MenuItemButton(
                                            key: ValueKey(
                                              'actions.calendar.monthOption.'
                                              '${month.year}-'
                                              '${month.month.toString().padLeft(2, '0')}',
                                            ),
                                            style: MenuItemButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                    vertical: 12,
                                                  ),
                                              minimumSize: const Size(0, 48),
                                              backgroundColor:
                                                  isVisibleMonth(month)
                                                  ? scheme.primaryContainer
                                                  : null,
                                              foregroundColor:
                                                  isVisibleMonth(month)
                                                  ? scheme.onPrimaryContainer
                                                  : scheme.onSurface,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _visibleMonth = month;
                                                _selectedDay = null;
                                              });
                                              _monthMenuController.close();
                                            },
                                            child: Text(
                                              Formatters.monthYear(
                                                month,
                                                languageCode,
                                              ),
                                            ),
                                          ),
                                      ],
                                      builder: (context, controller, child) {
                                        return Semantics(
                                          button: true,
                                          label: context.tr(
                                            'action.calendar.pickMonth',
                                          ),
                                          child: InkWell(
                                            onTap: () => controller.isOpen
                                                ? controller.close()
                                                : controller.open(),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            splashColor: scheme.primary
                                                .withValues(alpha: 0.08),
                                            highlightColor: scheme.primary
                                                .withValues(alpha: 0.08),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight: 48,
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      Formatters.monthYear(
                                                        _visibleMonth,
                                                        languageCode,
                                                      ),
                                                      key: const ValueKey(
                                                        'actions.calendar.monthLabel',
                                                      ),
                                                      maxLines: 3,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: scheme
                                                                .onSurfaceVariant,
                                                          ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 2),
                                                  Icon(
                                                    Icons.arrow_drop_down,
                                                    size: 18,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              _MonthArrow(
                                buttonKey: const ValueKey(
                                  'actions.calendar.today',
                                ),
                                tooltip: context.tr('action.calendar.today'),
                                icon: Icons.today_outlined,
                                foregroundColor: scheme.primary,
                                onPressed: _goToToday,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label: context.tr('action.calendar.weekdays'),
                            child: ExcludeSemantics(
                              child: SizedBox(
                                height: 24,
                                child: Row(
                                  children: [
                                    for (
                                      var index = 0;
                                      index < weekdayLabels.length;
                                      index++
                                    )
                                      Expanded(
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              weekdayLabels[index],
                                              key: ValueKey(
                                                'actions.calendar.weekday.$index',
                                              ),
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          for (var row = 0; row < weekRows; row++)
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
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _MonthArrow(
                            buttonKey: const ValueKey(
                              'actions.calendar.previous',
                            ),
                            tooltip: context.tr(
                              'action.calendar.previousMonth',
                            ),
                            icon: Icons.chevron_left,
                            onPressed: canGoPrevious
                                ? () => _changeMonth(-1)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          _MonthArrow(
                            buttonKey: const ValueKey('actions.calendar.next'),
                            tooltip: context.tr('action.calendar.nextMonth'),
                            icon: Icons.chevron_right,
                            onPressed: canGoNext ? () => _changeMonth(1) : null,
                          ),
                        ],
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 32),
                        child: Center(
                          child: monthItems.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        context.tr(
                                          'action.calendar.emptyMonth',
                                        ),
                                        key: const ValueKey(
                                          'actions.calendar.emptyMonth',
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (_typeFilter != null)
                                        TextButton(
                                          key: const ValueKey(
                                            'actions.calendar.clearTypeFilter',
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _typeFilter = null;
                                              _selectedDay = null;
                                            });
                                          },
                                          style: TextButton.styleFrom(
                                            foregroundColor: scheme.primary,
                                            minimumSize: const Size(0, 40),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                          ),
                                          child: Text(
                                            context.tr(
                                              'action.calendar.clearTypeFilter',
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                )
                              : _legend(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('action.calendar.typeFilter'),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              _filterRail(context, filterTypes),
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
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final options = <({String id, String label})>[
      (id: 'all', label: context.tr('action.calendar.filterAll')),
      for (final type in types)
        (id: type.id, label: context.tr('action.type.${type.id}')),
    ];

    return SingleChildScrollView(
      key: const ValueKey('actions.calendar.filters'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < options.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Builder(
              builder: (context) {
                final option = options[index];
                final selected = option.id == (_typeFilter?.id ?? 'all');
                return FilterChip(
                  key: ValueKey('actions.calendar.filter.${option.id}'),
                  label: Text(option.label, maxLines: 1),
                  labelStyle: textTheme.labelLarge?.copyWith(
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  selected: selected,
                  showCheckmark: true,
                  checkmarkColor: scheme.onPrimaryContainer,
                  onSelected: (_) {
                    setState(() {
                      _typeFilter = option.id == 'all'
                          ? null
                          : ActionType.fromId(option.id);
                      _selectedDay = null;
                    });
                  },
                  selectedColor: scheme.primaryContainer,
                  backgroundColor: scheme.surface,
                  side: BorderSide(
                    color: selected
                        ? Colors.transparent
                        : scheme.outlineVariant,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  /// Explains the event dot and the joined-action check. The joined item is
  /// shown in every month once the user has any joined action, so the legend
  /// does not appear or disappear when navigating.
  Widget _legend(BuildContext context) {
    final scheme = context.colorScheme;
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: scheme.onSurfaceVariant);

    return Wrap(
      key: const ValueKey('actions.calendar.legend'),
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
          color: AppColors.coralDeep,
          label: context.tr('action.calendar.legendJoined'),
          style: style,
          icon: Icons.check_circle,
        ),
      ],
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
    final shown = upcoming.take(5).toList(growable: false);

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
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              upcoming.length > shown.length
                  ? context.tr('action.calendar.upcomingCount', {
                      'shown': '${shown.length}',
                      'total': '${upcoming.length}',
                    })
                  : actionCountLabel(context, shown.length),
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
          for (final item in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _UpcomingActionCard(
                key: ValueKey('actions.calendar.upcoming.${item.id}'),
                item: item,
                now: widget.now,
                languageCode: languageCode,
                registered: widget.joinedIds.contains(item.id),
                onTap: () => widget.onActionSelected(item.id),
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
    final hasJoined = dayActions.any(
      (item) => widget.joinedIds.contains(item.id),
    );
    final isToday = DateUtils.isSameDay(day, widget.now);
    final selected =
        _selectedDay != null && DateUtils.isSameDay(day, _selectedDay);
    final countLabel = hasActions
        ? actionCountLabel(context, dayActions.length)
        : context.tr('action.calendar.empty');
    final semanticsCount = hasActions
        ? countLabel
        : context.tr('action.calendar.emptyHint');
    final joinedSuffix = hasJoined
        ? ' · ${context.tr('action.calendar.legendJoined')}'
        : '';
    final todaySuffix = isToday
        ? ' · ${context.tr('action.calendar.today')}'
        : '';

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${Formatters.date(day, languageCode)}. '
          '$semanticsCount$joinedSuffix$todaySuffix',
      onTap: () => _selectDay(day),
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey('actions.calendar.day.${_dateKey(day)}'),
          onTap: () => _selectDay(day),
          customBorder: const CircleBorder(),
          splashColor: scheme.primary.withValues(alpha: 0.12),
          highlightColor: scheme.primary.withValues(alpha: 0.12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final maxDaySize = textScale >= 1.3 ? 48.0 : 40.0;
              final daySize = (constraints.maxWidth - 2).clamp(
                32.0,
                maxDaySize,
              );

              return Center(
                child: Container(
                  key: ValueKey('actions.calendar.dayCircle.${_dateKey(day)}'),
                  width: daySize,
                  height: daySize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? scheme.primaryContainer : null,
                    border: !selected && isToday
                        ? Border.all(color: scheme.primary, width: 1)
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
                          style: textTheme.bodyLarge?.copyWith(
                            height: 1,
                            fontWeight: selected || isToday
                                ? FontWeight.w600
                                : hasActions
                                ? FontWeight.w500
                                : FontWeight.w400,
                            color: selected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                          ),
                        ),
                        if (hasActions) ...[
                          const SizedBox(height: 4),
                          _DayMarker(
                            key: ValueKey(
                              'actions.calendar.events.${_dateKey(day)}',
                            ),
                            joined: hasJoined,
                            selected: selected,
                            joinedKey: ValueKey(
                              'actions.calendar.joinedMarker.${_dateKey(day)}',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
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
    final wasSelected =
        _selectedDay != null && DateUtils.isSameDay(day, _selectedDay);
    setState(() => _selectedDay = day);

    // A day without actions only highlights on the first tap. A second tap on
    // the already-selected day opens the empty-day sheet; event days open
    // immediately.
    if (dayItems.isEmpty && !wasSelected) return;

    final actionId = await showActionDateSheet(
      context,
      day: day,
      items: dayItems,
      now: widget.now,
      joinedIds: widget.joinedIds,
    );
    if (!mounted) return;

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
      // Highlight today as well as returning to its month, so the shortcut
      // gives immediate visual feedback.
      _selectedDay = DateUtils.dateOnly(widget.now);
    });
  }

  String _dateKey(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final dayOfMonth = day.day.toString().padLeft(2, '0');
    return '${day.year}-$month-$dayOfMonth';
  }
}

class _DayMarker extends StatelessWidget {
  const _DayMarker({
    super.key,
    required this.joined,
    required this.selected,
    required this.joinedKey,
  });

  final bool joined;
  final bool selected;
  final Key joinedKey;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final color = selected ? scheme.onPrimaryContainer : scheme.primary;

    if (!joined) {
      return Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
    }

    return Icon(
      Icons.check_circle,
      key: joinedKey,
      size: 11,
      color: selected ? scheme.onPrimaryContainer : AppColors.coralDeep,
    );
  }
}

/// Date-led preview of the next action. Different from the day-sheet row on
/// purpose: "Aksi terdekat" answers when/what next, so the date tile leads and
/// the row stays compact instead of repeating the full day-sheet anatomy.
class _UpcomingActionCard extends StatelessWidget {
  const _UpcomingActionCard({
    super.key,
    required this.item,
    required this.now,
    required this.languageCode,
    required this.registered,
    required this.onTap,
  });

  final ActionItem item;
  final DateTime now;
  final String languageCode;
  final bool registered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeRange =
        '${Formatters.time(item.startsAt, languageCode)}'
        '–${Formatters.time(item.endsAt, languageCode)}';
    final meta = '$timeRange · ${context.tr('action.type.${item.type.id}')}';
    final month = Formatters.monthShort(
      item.startsAt,
      languageCode,
    ).toUpperCase();

    return Card(
      margin: EdgeInsets.zero,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${item.startsAt.day}',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      month,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        ActionStatusChip(
                          status: item.statusAt(now),
                          compact: true,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (registered) ...[
                          const SizedBox(width: 8),
                          Semantics(
                            label: context.tr('action.calendar.registered'),
                            child: const Icon(
                              Icons.check_circle,
                              size: 14,
                              color: AppColors.coralDeep,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.locationName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.foregroundColor,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerHighest,
        foregroundColor: foregroundColor ?? scheme.onSurfaceVariant,
        disabledBackgroundColor: scheme.surfaceContainerHighest.withValues(
          alpha: 0.48,
        ),
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
        minimumSize: const Size(40, 40),
        fixedSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.style,
    this.icon,
  });

  final Color color;
  final String label;
  final TextStyle? style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 11, color: color)
        else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}

/// Number of week rows actually needed by the month. `calendarGrid` pads to six
/// weeks to keep the math simple; the calendar drops trailing empty rows so the
/// month controls sit directly under the last date instead of under a blank row.
int _visibleWeekRows(List<DateTime?> slots) {
  var rows = slots.length ~/ 7;
  while (rows > 1) {
    final start = (rows - 1) * 7;
    final end = start + 7;
    if (slots.sublist(start, end).any((day) => day != null)) break;
    rows -= 1;
  }
  return rows;
}
