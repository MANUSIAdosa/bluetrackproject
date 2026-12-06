import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_segmented_button_style.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../../notification/application/notification_providers.dart';
import '../../domain/explore_map_data.dart';
import 'condition_label.dart';
import 'filter_sheet.dart';

/// Compact gradient header of Jelajahi: identity, one quick-access overflow
/// menu, search and filter.
///
/// The header is intentionally short: monitoring, saved projects and
/// notifications share one overflow menu, while search and filter stay visible.
/// The view switch, category rail and active filter tokens live below it so
/// they never eat the viewport.
class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.filterActiveCount,
    required this.onFilterPressed,
    required this.onMonitoringPressed,
    required this.onNotificationsPressed,
    required this.saved,
    required this.savedCount,
    required this.onSavedChanged,
  });

  final TextEditingController searchController;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final int filterActiveCount;
  final VoidCallback onFilterPressed;

  /// Quick-access actions grouped under one overflow menu. Keeping them
  /// explicit (rather than deriving them inside the header) lets the page own
  /// routing and keeps the header testable without a GoRouter.
  final VoidCallback onMonitoringPressed;
  final VoidCallback onNotificationsPressed;
  final bool saved;
  final int savedCount;
  final ValueChanged<bool> onSavedChanged;

  @override
  Widget build(BuildContext context) {
    // The full hint ellipsizes on narrow windows and at large text; the short
    // one still names the search scope.
    final compactHint =
        MediaQuery.sizeOf(context).width < 380 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;

    // Flat Material 3 top app bar: the interest deck below owns the colour.
    return Container(
      key: const ValueKey('explore.header'),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: context.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          // Keep the app bar content on the same 840dp column as the list so
          // a wide window never shows a full-width title beside inset content.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.spacingLG,
                AppDimens.spacingSM,
                AppDimens.spacingLG,
                AppDimens.spacingSM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('explore.title'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontSize: 20,
                                color: context.colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      _ExploreQuickAccess(
                        onMonitoringPressed: onMonitoringPressed,
                        onNotificationsPressed: onNotificationsPressed,
                        saved: saved,
                        savedCount: savedCount,
                        onSavedChanged: onSavedChanged,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimens.spacingSM),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          onChanged: onQueryChanged,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: context.tr(
                              compactHint
                                  ? 'p03_search_hint_short'
                                  : 'p03_search_hint',
                            ),
                            hintStyle: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                            prefixIcon: Icon(
                              Icons.search,
                              size: 20,
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear, size: 20),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      side: BorderSide.none,
                                      foregroundColor:
                                          context.colorScheme.onSurfaceVariant,
                                    ),
                                    onPressed: onClearQuery,
                                  ),
                            filled: true,
                            // Tonal field instead of another hairline box.
                            fillColor:
                                context.colorScheme.surfaceContainerHighest,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimens.cardRadius,
                              ),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimens.cardRadius,
                              ),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimens.cardRadius,
                              ),
                              borderSide: BorderSide(
                                color: context.colorScheme.primary,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterButton(
                        key: const ValueKey('explore.filterButton'),
                        activeCount: filterActiveCount,
                        onPressed: onFilterPressed,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _ExploreQuickAction { monitoring, saved, notifications }

/// One 48dp overflow trigger replaces three separate header buttons. The menu
/// keeps the same destinations, state and counts; only the presentation is
/// grouped, so the title row no longer competes with three icons.
class _ExploreQuickAccess extends ConsumerWidget {
  const _ExploreQuickAccess({
    required this.onMonitoringPressed,
    required this.onNotificationsPressed,
    required this.saved,
    required this.savedCount,
    required this.onSavedChanged,
  });

  final VoidCallback onMonitoringPressed;
  final VoidCallback onNotificationsPressed;
  final bool saved;
  final int savedCount;
  final ValueChanged<bool> onSavedChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final unread = ref.watch(unreadCountProvider);

    return PopupMenuButton<_ExploreQuickAction>(
      key: const ValueKey('explore.quickAccess'),
      tooltip: context.tr('explore.moreActions'),
      position: PopupMenuPosition.under,
      icon: const Icon(Icons.more_vert, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      onSelected: (action) {
        switch (action) {
          case _ExploreQuickAction.monitoring:
            onMonitoringPressed();
          case _ExploreQuickAction.saved:
            onSavedChanged(!saved);
          case _ExploreQuickAction.notifications:
            onNotificationsPressed();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          key: const ValueKey('explore.monitoring'),
          value: _ExploreQuickAction.monitoring,
          child: _QuickAccessRow(
            icon: Icons.monitor_heart_outlined,
            label: context.tr('monitoring_title'),
          ),
        ),
        PopupMenuItem(
          key: const ValueKey('explore.scope.saved'),
          value: _ExploreQuickAction.saved,
          child: _QuickAccessRow(
            icon: saved ? Icons.bookmark : Icons.bookmark_outline,
            label: context.tr('explore.savedProjects'),
            selected: saved,
            toggled: saved,
            hint: context.tr(
              saved ? 'explore.savedFilter.off' : 'explore.savedFilter.on',
            ),
            trailing: savedCount > 0
                ? _QuickAccessCount(
                    count: savedCount,
                    background: scheme.primaryContainer,
                    foreground: scheme.onPrimaryContainer,
                  )
                : null,
          ),
        ),
        PopupMenuItem(
          key: const ValueKey('explore.notifications'),
          value: _ExploreQuickAction.notifications,
          child: _QuickAccessRow(
            icon: Icons.notifications_outlined,
            label: context.tr('shell.notifications'),
            trailing: unread > 0
                ? _QuickAccessCount(
                    count: unread,
                    background: scheme.tertiary,
                    foreground: scheme.onTertiary,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _QuickAccessRow extends StatelessWidget {
  const _QuickAccessRow({
    required this.icon,
    required this.label,
    this.selected = false,
    this.toggled,
    this.hint,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool? toggled;
  final String? hint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      toggled: toggled,
      hint: hint,
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: selected ? scheme.primary : scheme.onSurface,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          if (selected) ...[
            const SizedBox(width: 6),
            Icon(Icons.check, size: 18, color: scheme.primary),
          ],
        ],
      ),
    );
  }
}

class _QuickAccessCount extends StatelessWidget {
  const _QuickAccessCount({
    required this.count,
    required this.background,
    required this.foreground,
  });

  final int count;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Compact two-segment control that shows both views and which one is active.
///
/// The results line owns it: the switch sits next to the count it affects.
/// Each segment pairs its icon with a visible label; below 340 dp the icon is
/// dropped so the labels still fit at 360 dp with large text. Tooltips and
/// semantics keep the same label for screen readers.
class ExploreViewSwitch extends StatelessWidget {
  const ExploreViewSwitch({
    super.key,
    required this.mapMode,
    required this.onChanged,
  });

  final bool mapMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // At large text the labels no longer fit a 320dp segment, so the switch
    // collapses to icon-only; the tooltip and semantics keep the full name.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final compact = scale >= 1.3;
    final showIcons = !compact && scale <= 1.0;

    ButtonSegment<bool> segment({
      required bool value,
      required String text,
      required IconData icon,
      required Key key,
    }) {
      return ButtonSegment<bool>(
        value: value,
        // Material 3 icon + label on normal text. On narrow phones the label
        // remains text-only; at large text the segment becomes icon-only.
        icon: compact
            ? Semantics(key: key, label: text, child: Icon(icon, size: 18))
            : showIcons
            ? Icon(icon, size: 18)
            : null,
        label: compact
            ? null
            : ConstrainedBox(
                key: key,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
                child: Center(child: Text(text, maxLines: 1)),
              ),
        tooltip: text,
      );
    }

    // Material 3 SegmentedButton: one control, two mutually exclusive views.
    // Component defaults provide shape, height, outline, padding and the
    // selected check icon; only the selected colour is pinned to the app.
    return SegmentedButton<bool>(
      segments: [
        segment(
          value: false,
          text: context.tr('explore.viewList'),
          icon: Icons.view_agenda_outlined,
          key: const ValueKey('explore.view.list'),
        ),
        segment(
          value: true,
          text: context.tr('explore.viewMap'),
          icon: Icons.map_outlined,
          key: const ValueKey('explore.view.map'),
        ),
      ],
      selected: <bool>{mapMode},
      multiSelectionEnabled: false,
      showSelectedIcon: true,
      onSelectionChanged: (values) {
        if (values.isEmpty) return;
        onChanged(values.first);
      },
      style: buildAppSegmentedButtonStyle(context),
    );
  }
}

/// Single-select category rail. Every category lives on one horizontally
/// scrollable FilterChip rail; "Semua" is text-only, the others carry artwork.
class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.categoryIds,
    required this.selectedId,
    required this.onSelected,
    this.horizontalPadding = 16,
  });

  final List<String> categoryIds;
  final String selectedId;
  final ValueChanged<String> onSelected;

  /// Horizontal inset, so the rail lines up with the content next to it.
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final labelLine = MediaQuery.textScalerOf(context).scale(14 * 1.2) * 2;
    final railHeight = math.max(56.0, 24 + labelLine);

    // Every category lives on one horizontally scrollable rail. Chips size to
    // their own label, so "Semua" stays text-only and the artwork categories
    // keep their own width; the rail scrolls instead of hiding categories
    // behind a More entry.
    final rail = ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemCount: categoryIds.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppDimens.spacingSM),
      itemBuilder: (context, index) {
        final id = categoryIds[index];
        return _CategoryOption(
          key: ValueKey('explore.category.$id'),
          categoryId: id,
          selected: id == selectedId,
          onTap: () => onSelected(id),
        );
      },
    );

    return SizedBox(height: railHeight, child: rail);
  }
}

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({
    super.key,
    required this.categoryId,
    required this.selected,
    required this.onTap,
  });

  final String categoryId;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.tr('cat.$categoryId');

    // Material 3 filter chip: 8dp corners, 32dp container, leading checkmark
    // when selected. The artwork is the chip's leading identity until the
    // checkmark takes that slot; selection still uses the app's ocean tonal
    // fill rather than a category-coloured surface.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FilterChip(
        label: Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: selected
                ? context.colorScheme.onPrimaryContainer
                : context.colorScheme.onSurfaceVariant,
          ),
        ),
        // "Semua" is text-only; the category chips keep their artwork.
        avatar: categoryId == 'semua'
            ? null
            : ExcludeSemantics(
                child: CategoryIcon(
                  category: categoryId,
                  size: 18,
                  color: selected
                      ? context.colorScheme.onPrimaryContainer
                      : null,
                ),
              ),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: context.colorScheme.primaryContainer,
        backgroundColor: context.colorScheme.surface,
        side: BorderSide(
          color: selected
              ? Colors.transparent
              : context.colorScheme.outlineVariant,
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

/// Opens the filter sheet, badged with the number of active filter groups.
///
/// On the gradient header it is a white tile so it reads as an action next to
/// the search field, not as another filter value.
class FilterButton extends StatelessWidget {
  const FilterButton({
    super.key,
    required this.activeCount,
    required this.onPressed,
  });

  final int activeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final active = activeCount > 0;
    final button = IconButton(
      tooltip: active
          ? context.tr('p03_filter_active', {'n': '$activeCount'})
          : context.tr('p03_filter_action'),
      icon: const Icon(Icons.tune, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: active
            ? context.colorScheme.primaryContainer
            : context.colorScheme.surfaceContainerHighest,
        side: BorderSide.none,
        foregroundColor: context.colorScheme.primary,
      ),
      onPressed: onPressed,
    );

    if (!active) return button;
    return Badge(
      key: const ValueKey('explore.filterCount'),
      backgroundColor: context.colorScheme.onPrimaryContainer,
      textColor: Colors.white,
      label: Text('$activeCount'),
      child: button,
    );
  }
}

/// Tokens for the filters that are narrowing the results, each labelled with
/// its dimension. This is the only place chips/tokens belong: they summarise
/// active state and can be removed — they never navigate or select a view.
class ActiveFilterBar extends StatelessWidget {
  const ActiveFilterBar({
    super.key,
    required this.selection,
    required this.onChanged,
    this.horizontalPadding = 16,
  });

  final ExploreFilterSelection selection;
  final ValueChanged<ExploreFilterSelection> onChanged;

  /// Horizontal inset. The Explore list already has its own padding, so it
  /// passes 0 to keep the tokens aligned with the cards.
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final tokens = <Widget>[
      if (selection.distance != DistanceBand.semua)
        _FilterToken(
          key: const ValueKey('explore.activeFilter.distance'),
          icon: Icons.straighten,
          label:
              '${context.tr('p03_filter_distance')}: '
              '${context.tr('p03_distance_${selection.distance.name}')}',
          onRemove: () =>
              onChanged(selection.copyWith(distance: DistanceBand.semua)),
        ),
      if (selection.condition != null)
        _FilterToken(
          key: const ValueKey('explore.activeFilter.condition'),
          icon: Icons.health_and_safety_outlined,
          label:
              '${context.tr('p03_map_condition')}: '
              '${selection.condition!.label(context)}',
          onRemove: () => onChanged(selection.copyWith(clearCondition: true)),
        ),
    ];

    if (tokens.isEmpty) return const SizedBox.shrink();

    return Padding(
      key: const ValueKey('explore.activeFilters'),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppDimens.spacingMD,
        horizontalPadding,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: AppDimens.spacingSM,
              runSpacing: AppDimens.spacingSM,
              children: tokens,
            ),
          ),
          const SizedBox(width: AppDimens.spacingXS),
          TextButton(
            key: const ValueKey('explore.clearFilters'),
            style: TextButton.styleFrom(
              // 12/700 ocean on the canvas is 3.88:1; deep ocean clears AA.
              foregroundColor: context.colorScheme.onPrimaryContainer,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.spacingSM,
              ),
              minimumSize: const Size(0, 48),
            ),
            // Clearing the sheet filters must not undo the category the user
            // picked on the rail.
            onPressed: () => onChanged(selection.withoutRefinements),
            child: Text(
              context.tr('p03_clear_all'),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterToken extends StatelessWidget {
  const _FilterToken({
    super.key,
    required this.icon,
    required this.label,
    required this.onRemove,
  });

  final IconData icon;
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    // Material 3 input chip owns both the activate and delete affordances, so
    // no outer InkWell is needed and screen readers get the standard actions.
    return InputChip(
      label: Text(
        label,
        maxLines: 1,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
      avatar: Icon(icon, size: 18, color: context.colorScheme.primary),
      onPressed: onRemove,
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close, size: 18),
      deleteIconColor: context.colorScheme.onSurfaceVariant,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

/// Slim result line above the list. It scrolls with the list so the fixed
/// header never eats the viewport.
///
/// The line owns the view switch: `Daftar | Peta` sits next to the count it
/// controls, so the user never has to look back up at the header. The count is
/// plain text — it is information, not a control. The map's category picker
/// floats over the map itself, keeping this line to one row.
class ExploreResultsBar extends StatelessWidget {
  const ExploreResultsBar({
    super.key,
    required this.count,
    required this.mapMode,
    required this.onViewChanged,
    this.loading = false,
  });

  final int count;
  final bool mapMode;
  final ValueChanged<bool> onViewChanged;

  /// While the first page loads the count is unknown; a skeleton keeps the
  /// line's height so nothing jumps when the number arrives.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.spacingLG,
        AppDimens.spacingMD,
        AppDimens.spacingLG,
        AppDimens.spacingSM,
      ),
      child: SizedBox(
        width: double.infinity,
        child: _ResultsLine(
          // The map's category picker now floats over the map itself, so the
          // results line only carries the count and the view switch.
          stacked: MediaQuery.sizeOf(context).width < 390,
          leading: loading
              ? const Skeleton(
                  key: ValueKey('explore.resultsCount'),
                  width: 88,
                  height: 18,
                  radius: 4,
                )
              : Text(
                  count == 1
                      ? context.tr('explore.projectCountOne')
                      : context.tr('explore.projectCount', {'n': '$count'}),
                  key: const ValueKey('explore.resultsCount'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    // Metadata, not an action: neutral ink keeps the view
                    // switch and the funding figures as the blue anchors.
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
          trailing: ExploreViewSwitch(
            mapMode: mapMode,
            onChanged: onViewChanged,
          ),
        ),
      ),
    );
  }
}

/// Count/category plus view switch.
///
/// On narrow phones the switch drops to a second line instead of dropping the
/// icons or wrapping its labels. On wider phones both stay on one line, with
/// the leading item taking the free space.
class _ResultsLine extends StatelessWidget {
  const _ResultsLine({
    required this.stacked,
    required this.leading,
    required this.trailing,
  });

  final bool stacked;
  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: leading),
          const SizedBox(height: AppDimens.spacingSM),
          Align(alignment: Alignment.centerRight, child: trailing),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: leading),
        ),
        const SizedBox(width: AppDimens.spacingSM),
        trailing,
      ],
    );
  }
}

class MapCategoryChip extends StatelessWidget {
  const MapCategoryChip({
    super.key,
    required this.categoryId,
    required this.onPressed,
  });

  final String categoryId;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final all = categoryId == 'semua';
    final label = all
        ? context.tr('p03_category_label')
        : context.tr('cat.$categoryId');

    // Material 3 action chip: the chip triggers the picker. The trailing caret
    // marks it as a picker rather than a passive label.
    return ActionChip(
      key: const ValueKey('explore.mapCategoryChip'),
      // "Semua" is text-only; the category chip keeps artwork for a real
      // category.
      avatar: all
          ? null
          : ExcludeSemantics(
              child: CategoryIcon(category: categoryId, size: 18),
            ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, maxLines: 1),
          Icon(
            Icons.arrow_drop_down,
            size: 18,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
      onPressed: onPressed,
      tooltip: context.tr('p03_category_pick'),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
