import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/state/app_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/explore_map_data.dart';
import 'condition_label.dart';

/// The filters Jelajahi applies to both the list and the map.
///
/// `'semua'` / [DistanceBand.semua] / `null` mean "no filter", so the category
/// selector, the search field and the sheet all write into the same selection.
class ExploreFilterSelection {
  const ExploreFilterSelection({
    this.category = 'semua',
    this.distance = DistanceBand.semua,
    this.condition,
  });

  final String category;
  final DistanceBand distance;
  final ProjectCondition? condition;

  static const ExploreFilterSelection none = ExploreFilterSelection();

  /// Number of sheet filters that are narrowing the results — badged on the
  /// filter button. Category is not included: it lives on the rail, not in the
  /// sheet, so counting it would light up a badge with nothing to clear there.
  int get activeCount =>
      (distance == DistanceBand.semua ? 0 : 1) + (condition == null ? 0 : 1);

  /// Whether any dimension narrows the list, including the rail category. The
  /// active-filter tokens use this so a category-only selection still shows.
  bool get hasAny => category != 'semua' || activeCount > 0;

  /// The same selection with the sheet-owned filters cleared. Reset inside the
  /// sheet must not change the category the user picked on the rail.
  ExploreFilterSelection get withoutRefinements =>
      ExploreFilterSelection(category: category);

  ExploreFilterSelection copyWith({
    String? category,
    DistanceBand? distance,
    ProjectCondition? condition,
    bool clearCondition = false,
  }) => ExploreFilterSelection(
    category: category ?? this.category,
    distance: distance ?? this.distance,
    condition: clearCondition ? null : (condition ?? this.condition),
  );
}

/// Opens the filter sheet and returns the new selection, or null when the user
/// dismisses the sheet without applying anything.
///
/// [countFor] receives the draft selection so the footer can preview how many
/// projects the draft would keep; the page owns that calculation, so the sheet
/// never duplicates the filtering rules.
Future<ExploreFilterSelection?> showExploreFilterSheet(
  BuildContext context, {
  required ExploreFilterSelection selection,
  required String userLocationLabel,
  int Function(ExploreFilterSelection draft)? countFor,
}) => showModalBottomSheet<ExploreFilterSelection>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: context.colorScheme.surface,
  builder: (_) => _ExploreFilterSheet(
    selection: selection,
    userLocationLabel: userLocationLabel,
    countFor: countFor,
  ),
);

class _ExploreFilterSheet extends StatefulWidget {
  const _ExploreFilterSheet({
    required this.selection,
    required this.userLocationLabel,
    this.countFor,
  });

  final ExploreFilterSelection selection;
  final String userLocationLabel;
  final int Function(ExploreFilterSelection draft)? countFor;

  @override
  State<_ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<_ExploreFilterSheet> {
  late ExploreFilterSelection _draft = widget.selection;

  @override
  Widget build(BuildContext context) {
    final count = widget.countFor?.call(_draft);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        key: const ValueKey('explore.filter.sheet'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('p03_filter_title'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('explore.filter.close'),
                    tooltip: context.tr('p03_filter_close'),
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FilterGroup(
                      title: context.tr('p03_filter_distance'),
                      helper: context.tr('p03_distance_reference', {
                        'place': widget.userLocationLabel,
                      }),
                      children: [
                        for (final band in DistanceBand.values)
                          _FilterOption(
                            key: ValueKey(
                              'explore.filter.distance.${band.name}',
                            ),
                            label: context.tr('p03_distance_${band.name}'),
                            selected: _draft.distance == band,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(distance: band),
                            ),
                          ),
                      ],
                    ),
                    _FilterGroup(
                      title: context.tr('p03_filter_condition'),
                      helper: context.tr('p03_filter_condition_helper'),
                      children: [
                        _FilterOption(
                          key: const ValueKey('explore.filter.condition.semua'),
                          label: context.tr('p03_filter_all'),
                          selected: _draft.condition == null,
                          onTap: () => setState(
                            () =>
                                _draft = _draft.copyWith(clearCondition: true),
                          ),
                        ),
                        for (final condition in ProjectCondition.values)
                          _FilterOption(
                            key: ValueKey(
                              'explore.filter.condition.${condition.id}',
                            ),
                            label: condition.label(context),
                            selected: _draft.condition == condition,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                condition: condition,
                              ),
                            ),
                          ),
                      ],
                    ),
                    // One honest disclosure for the simulated distances,
                    // instead of a "(mock)" qualifier on every label.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        context.tr('explore.mockNotice'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    // No connectivity package exists, so the offline state can
                    // only be set by hand. The switch is debug-only.
                    if (kDebugMode) ...[
                      const SizedBox(height: 4),
                      const _OfflineDebugSwitch(),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: context.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: context.colorScheme.outlineVariant),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (count == 0) ...[
                    Text(
                      context.tr('p03_filter_zero_hint'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: OutlinedButton(
                          key: const ValueKey('explore.filter.reset'),
                          // Ocean label is 4.10:1; deep ocean clears AA.
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                context.colorScheme.onPrimaryContainer,
                          ),
                          onPressed: () => setState(
                            () => _draft = _draft.withoutRefinements,
                          ),
                          child: Text(context.tr('p03_filter_reset')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5,
                        child: FilledButton(
                          key: const ValueKey('explore.filter.apply'),
                          // White on ocean is 4.10:1; deep ocean clears AA.
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                context.colorScheme.onPrimaryContainer,
                          ),
                          onPressed: () => Navigator.of(context).pop(_draft),
                          child: Text(
                            count == null
                                ? context.tr('p03_filter_apply')
                                : context.tr('p03_filter_result_count', {
                                    'n': '$count',
                                  }),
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
    );
  }
}

/// One filter dimension: a titled card so the groups never blur together.
class _FilterGroup extends StatelessWidget {
  const _FilterGroup({
    required this.title,
    required this.children,
    this.helper,
  });

  final String title;
  final String? helper;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        border: Border.all(color: context.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.colorScheme.onSurface,
                  ),
                ),
                if (helper != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    helper!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          ...children,
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Radio-style row: one tap target per option, no chip semantics.
class _FilterOption extends StatelessWidget {
  const _FilterOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Material 3 radio row: one tap target per option, with an explicit
    // unselected outline colour that clears the 3:1 non-text contrast bar.
    return RadioGroup<bool>(
      groupValue: selected,
      onChanged: (_) => onTap(),
      child: Material(
        color: Colors.transparent,
        child: RadioListTile<bool>(
          value: true,
          title: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? context.colorScheme.onPrimaryContainer
                  : context.colorScheme.onSurface,
            ),
          ),
          activeColor: context.colorScheme.primary,
          fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? context.colorScheme.primary
                : context.colorScheme.onSurfaceVariant,
          ),
          selected: selected,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

/// Debug-only offline override. Flips the app-wide [OfflineController] so the
/// offline banner and the saved-only list can be demoed without disconnecting
/// the device; the next real connectivity change still updates the controller.
class _OfflineDebugSwitch extends StatelessWidget {
  const _OfflineDebugSwitch();

  @override
  Widget build(BuildContext context) {
    final offline = OfflineController.instance;
    return ListenableBuilder(
      listenable: offline,
      builder: (context, _) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: offline.offline,
        title: Text(context.tr('p03_simulate_offline')),
        onChanged: (value) => offline.setOffline(value),
      ),
    );
  }
}
