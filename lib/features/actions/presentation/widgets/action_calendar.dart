import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_localizations/syncfusion_localizations.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/action_item.dart';
import 'action_calendar_math.dart';
import 'action_agenda_row.dart';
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

  /// Joined actions keep their check alongside the total and in the sheet.
  final Set<String> joinedIds;

  @override
  State<ActionCalendar> createState() => _ActionCalendarState();
}

class _ActionCalendarState extends State<ActionCalendar> {
  late DateTime _visibleMonth;
  DateTime? _selectedDay;
  ActionType? _typeFilter;
  final MenuController _monthMenuController = MenuController();

  final _calendar = CalendarController();

  @override
  void dispose() {
    _calendar.dispose();
    super.dispose();
  }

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
    final days = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final offset = DateUtils.firstDayOffset(
      _visibleMonth.year,
      _visibleMonth.month,
      localizations,
    );
    final weekRows = ((days + offset) / 7).ceil();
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
    final dateHeight = (12 + 16 * textScale).clamp(28.0, 40.0);
    // Every row reserves the full marker capacity, even on quiet days, so the
    // calendar height stays consistent regardless of how many actions a day has.
    final requiredHeight = dateHeight + 2 + _DayMarker.maxHeight + 4;
    final cellHeight = requiredHeight < 48 ? 48.0 : requiredHeight;
    final gridHeight = cellHeight * weekRows;

    final horizontalPadding = MediaQuery.sizeOf(context).width < 360
        ? 4.0
        : 16.0;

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
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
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
                                                _calendar.displayDate = month;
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
                                                      style:
                                                          (textScale > 1.3
                                                                  ? textTheme
                                                                        .titleMedium
                                                                  : textTheme
                                                                        .titleLarge)
                                                              ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: scheme
                                                                    .onSurface,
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
                              _MonthArrow(
                                buttonKey: const ValueKey(
                                  'actions.calendar.next',
                                ),
                                tooltip: context.tr(
                                  'action.calendar.nextMonth',
                                ),
                                icon: Icons.chevron_right,
                                onPressed: canGoNext
                                    ? () => _changeMonth(1)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                monthItems.length == 1
                                    ? context.tr(
                                        'action.calendar.monthSummaryOne',
                                      )
                                    : context.tr(
                                        'action.calendar.monthSummary',
                                        {'n': '${monthItems.length}'},
                                      ),
                                key: const ValueKey(
                                  'actions.calendar.monthCount',
                                ),
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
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
                          // Syncfusion needs six weeks for month-by-month swipes.
                          // Crop only the unused trailing rows on short months.
                          SizedBox(
                            height: gridHeight,
                            child: ClipRect(
                              child: OverflowBox(
                                alignment: Alignment.topCenter,
                                minHeight: cellHeight * 6,
                                maxHeight: cellHeight * 6,
                                child: Localizations.override(
                                  context: context,
                                  delegates: const [
                                    SfGlobalLocalizations.delegate,
                                  ],
                                  child: SfCalendarTheme(
                                    data: SfCalendarThemeData(
                                      selectionBorderColor: scheme.surface,
                                    ),
                                    child: SfCalendar(
                                      controller: _calendar,
                                      view: CalendarView.month,
                                      initialDisplayDate: _visibleMonth,
                                      minDate: earliest,
                                      maxDate: DateTime(
                                        latest.year,
                                        latest.month + 1,
                                        0,
                                      ),
                                      firstDayOfWeek: firstDayOfWeek == 0
                                          ? 7
                                          : firstDayOfWeek,
                                      headerHeight: 0,
                                      headerDateFormat: ' ', // The accessible month picker is above the grid.
                                      viewHeaderHeight: 0,
                                      todayHighlightColor: Colors.transparent,
                                      cellBorderColor: Colors.transparent,
                                      selectionDecoration:
                                          const BoxDecoration(),
                                      monthViewSettings:
                                          const MonthViewSettings(
                                            showTrailingAndLeadingDates: false,
                                          ),
                                      onViewChanged: (details) {
                                        final dates = details.visibleDates;
                                        if (dates.isEmpty) return;
                                        final month = monthOf(
                                          dates[dates.length ~/ 2],
                                        );
                                        if (month == _visibleMonth) return;
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              if (!mounted) return;
                                              setState(() {
                                                _visibleMonth = month;
                                                _selectedDay = null;
                                              });
                                            });
                                      },
                                      monthCellBuilder: (context, details) =>
                                          _dayCell(
                                            context,
                                            details.date,
                                            dateHeight,
                                            languageCode,
                                            filteredItems,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
              const SizedBox(height: 16),
              Text(
                context.tr('action.calendar.typeFilter'),
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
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
                  avatar: selected
                      ? Icon(
                          Icons.check,
                          size: 16,
                          color: scheme.onPrimaryContainer,
                        )
                      : option.id == 'all'
                      ? null
                      : Icon(
                          Icons.circle,
                          size: 12,
                          color: actionTypeColor(ActionType.fromId(option.id)),
                        ),
                  label: Text(option.label, maxLines: 1),
                  labelStyle: textTheme.labelLarge?.copyWith(
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (value) {
                    setState(() {
                      _typeFilter = option.id == 'all' || !value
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

  /// Keep the marker key consistent when navigating between months.
  Widget _legend(BuildContext context) {
    final scheme = context.colorScheme;
    final style = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: scheme.onSurfaceVariant);

    Widget entry(Widget marker, String key) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: marker),
        const SizedBox(width: 4),
        Flexible(child: Text(context.tr(key), style: style)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Wrap(
        key: const ValueKey('actions.calendar.legend'),
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          entry(
            const Icon(Icons.more_horiz, size: 16, color: AppColors.oceanDeep),
            'action.calendar.legendMore',
          ),
          entry(
            const Icon(
              Icons.check_circle,
              size: 14,
              color: AppColors.coralDeep,
            ),
            'action.calendar.legendJoined',
          ),
          Text(context.tr('action.calendar.legendTheme'), style: style),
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
    final shown = upcoming.take(5).toList(growable: false);

    return Column(
      key: const ValueKey('actions.calendar.upcoming'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Text(
                context.tr('action.calendar.upcoming'),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (upcoming.isNotEmpty)
              Flexible(
                child: Text(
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
    DateTime day,
    double dateHeight,
    String languageCode,
    List<ActionItem> items,
  ) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final dayActions = actionsOnDay(items, day);
    final hasActions = dayActions.isNotEmpty;
    final joinedCount = dayActions
        .where((item) => widget.joinedIds.contains(item.id))
        .length;
    final isToday = DateUtils.isSameDay(day, widget.now);
    final selected =
        _selectedDay != null && DateUtils.isSameDay(day, _selectedDay);
    final types = ActionType.values
        .where((type) => dayActions.any((a) => a.type == type))
        .toList();
    final semanticsCount = hasActions
        ? [
            actionCountLabel(context, dayActions.length),
            for (final type in types) context.tr('action.type.${type.id}'),
          ].join(' · ')
        : context.tr('action.calendar.emptyHint');
    final joinedSuffix = joinedCount > 0
        ? ' · ${context.tr('action.calendar.joinedCount', {'n': '$joinedCount'})}'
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
          borderRadius: BorderRadius.circular(12),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          overlayColor: const WidgetStatePropertyAll<Color?>(
            Colors.transparent,
          ),
          child: Container(
            key: ValueKey('actions.calendar.cell.${_dateKey(day)}'),
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: hasActions ? scheme.primaryContainer : null,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final joined = joinedCount > 0;
                // The joined check sits beside the date circle instead of on
                // top of it, so narrow cells and large text never hide digits.
                final available = constraints.maxWidth - 16;
                final circleSize = joined && available < dateHeight
                    ? available
                    : dateHeight;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (selected)
                      Positioned.fill(
                        child: DecoratedBox(
                          key: ValueKey(
                            'actions.calendar.outline.${_dateKey(day)}',
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.oceanDeep,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 0,
                      height: dateHeight,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              key: ValueKey(
                                'actions.calendar.dayCircle.${_dateKey(day)}',
                              ),
                              width: circleSize,
                              height: circleSize,
                              padding: const EdgeInsets.all(3),
                              decoration: isToday
                                  ? const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.oceanDeep,
                                    )
                                  : null,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${day.day}',
                                  style: textTheme.bodyLarge?.copyWith(
                                    height: 1,
                                    fontWeight:
                                        selected || isToday || hasActions
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: isToday
                                        ? AppColors.surface
                                        : hasActions || selected
                                        ? AppColors.oceanDeep
                                        : scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            if (joined) ...[
                              const SizedBox(width: 2),
                              Icon(
                                Icons.check_circle,
                                key: ValueKey(
                                  'actions.calendar.joinedMarker.'
                                  '${_dateKey(day)}',
                                ),
                                size: 14,
                                color: AppColors.coralDeep,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (hasActions)
                      Positioned(
                        left: 2,
                        right: 2,
                        top: dateHeight + 2,
                        child: _DayMarker(
                          key: ValueKey(
                            'actions.calendar.events.${_dateKey(day)}',
                          ),
                          actions: dayActions,
                        ),
                      ),
                  ],
                );
              },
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
    final next = DateUtils.addMonthsToMonthDate(_visibleMonth, delta);
    setState(() {
      _visibleMonth = next;
      _selectedDay = null;
      _calendar.displayDate = next;
    });
  }

  void _goToToday() {
    setState(() {
      _visibleMonth = monthOf(widget.now);
      _calendar.displayDate = _visibleMonth;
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
  const _DayMarker({super.key, required this.actions});

  final List<ActionItem> actions;
  static const limit = 5;
  static const lineHeight = 6.0;
  static const moreSize = 10.0;
  static const maxHeight = limit * lineHeight + moreSize;

  @override
  Widget build(BuildContext context) {
    // Reserve a row for each theme, then fill gaps in start-time order.
    final seen = <ActionType>{};
    final shown = actions.where((a) => seen.add(a.type)).take(limit).toSet();
    for (final action in actions) {
      if (shown.length == limit) break;
      shown.add(action);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final action in actions.where(shown.contains))
          Container(
            key: ValueKey('actions.calendar.line.${action.id}'),
            height: lineHeight,
            decoration: ShapeDecoration(
              color: actionTypeColor(action.type),
              shape: StadiumBorder(
                side: BorderSide(color: context.colorScheme.primaryContainer),
              ),
            ),
          ),
        if (actions.length > limit)
          const Icon(
            Icons.more_horiz,
            size: moreSize,
            color: AppColors.oceanDeep,
          ),
      ],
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
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 48,
                  child: Container(
                    key: ValueKey('actions.calendar.upcoming.date.${item.id}'),
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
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
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ActionAgendaDetails(
                    item: item,
                    now: now,
                    languageCode: languageCode,
                    registered: registered,
                    keyPrefix: 'actions.calendar.upcoming',
                  ),
                ),
              ],
            ),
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
