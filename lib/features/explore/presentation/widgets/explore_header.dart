import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/notification_bell.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../domain/explore_map_data.dart';
import 'condition_label.dart';
import 'filter_sheet.dart';

/// Compact gradient header of Jelajahi: identity, saved scope, search and
/// filter.
///
/// The header is intentionally short: saved, search and filter are primary
/// actions and stay reachable, while the view switch, category rail and active
/// filter tokens live below it so they never eat the viewport.
class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.filterActiveCount,
    required this.onFilterPressed,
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
                      SavedScopeButton(
                        saved: saved,
                        savedCount: savedCount,
                        onChanged: onSavedChanged,
                      ),
                      const SizedBox(width: 8),
                      const NotificationBell(),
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
    final compact = scale > 1.3;
    final showIcons =
        !compact && MediaQuery.sizeOf(context).width >= 340 && scale <= 1.0;
    final labelStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w700);

    Widget label(String text, IconData icon, Key key) => ConstrainedBox(
      key: key,
      // A minimum, not a fixed width: normal text can grow without overflowing
      // the segment, while the 48dp touch target stays guaranteed.
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Center(
        child: compact
            ? Semantics(label: text, child: Icon(icon, size: 20))
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcons) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 4),
                  ],
                  Text(text, maxLines: 1, style: labelStyle),
                ],
              ),
      ),
    );

    // Material 3 SegmentedButton: one control, two mutually exclusive views.
    // The keyed 48dp label boxes keep the stable test hooks and touch targets.
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment<bool>(
          value: false,
          label: label(
            context.tr('explore.viewList'),
            Icons.view_agenda_outlined,
            const ValueKey('explore.view.list'),
          ),
          tooltip: context.tr('explore.viewList'),
        ),
        ButtonSegment<bool>(
          value: true,
          label: label(
            context.tr('explore.viewMap'),
            Icons.map_outlined,
            const ValueKey('explore.view.map'),
          ),
          tooltip: context.tr('explore.viewMap'),
        ),
      ],
      selected: <bool>{mapMode},
      multiSelectionEnabled: false,
      showSelectedIcon: false,
      onSelectionChanged: (values) {
        if (values.isEmpty) return;
        onChanged(values.first);
      },
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(64, 48)),
        shape: WidgetStateProperty.all(const StadiumBorder()),
        side: WidgetStateProperty.all(
          BorderSide(color: context.colorScheme.outlineVariant),
        ),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 8),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          // Selection is tonal across the app: the bottom bar, saved chip and
          // category chips all use the same 12% ocean cue.
          (states) => states.contains(WidgetState.selected)
              ? context.colorScheme.primaryContainer
              : context.colorScheme.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? context.colorScheme.onPrimaryContainer
              : context.colorScheme.onSurface,
        ),
        textStyle: WidgetStateProperty.all(labelStyle),
      ),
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

    // Selection is tonal: 12% ocean with a deep-ocean label and ocean border,
    // the same cue as the bottom bar and saved chip. The artwork still carries
    // category identity; no shadow is used anywhere.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FilterChip(
        label: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            height: 1.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected
                ? context.colorScheme.onPrimaryContainer
                : context.colorScheme.onSurface,
          ),
        ),
        // "Semua" is text-only; the category chips keep their artwork.
        avatar: categoryId == 'semua'
            ? null
            : ExcludeSemantics(
                child: CategoryIcon(
                  category: categoryId,
                  size: 20,
                  color: selected
                      ? context.colorScheme.onPrimaryContainer
                      : null,
                ),
              ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        labelPadding: const EdgeInsets.only(left: 2, right: 4),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        backgroundColor: context.colorScheme.surface,
        selectedColor: context.colorScheme.primaryContainer,
        side: BorderSide(
          color: selected
              ? context.colorScheme.primary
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

/// Saved scope as a compact header action: an icon-only 48dp bookmark with a
/// count badge when the collection is not empty. The icon fills and takes the
/// primary container while active; no text label is drawn.
class SavedScopeButton extends StatelessWidget {
  const SavedScopeButton({
    super.key,
    required this.saved,
    required this.savedCount,
    required this.onChanged,
  });

  final bool saved;
  final int savedCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final button = IconButton(
      key: const ValueKey('explore.scope.saved'),
      tooltip: context.tr(
        saved ? 'explore.savedFilter.off' : 'explore.savedFilter.on',
      ),
      isSelected: saved,
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: saved ? scheme.primaryContainer : scheme.surface,
        foregroundColor: scheme.primary,
        side: BorderSide(color: saved ? scheme.primary : scheme.outlineVariant),
      ),
      onPressed: () => onChanged(!saved),
    );

    // Icon-only scope toggle, sized exactly like the notification bell. The
    // saved count is a small badge, so the header never carries a text label.
    return Semantics(
      button: true,
      toggled: saved,
      label: context.tr('explore.savedProjects'),
      onTap: () => onChanged(!saved),
      child: savedCount > 0
          ? Badge(
              backgroundColor: scheme.onPrimaryContainer,
              textColor: scheme.onPrimary,
              label: Text('$savedCount'),
              child: button,
            )
          : button,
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
    // Material 3 InputChip owns both the activate and delete affordances, so
    // no outer InkWell is needed and screen readers get the standard actions.
    return InputChip(
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: context.colorScheme.onSurface,
        ),
      ),
      avatar: Icon(
        icon,
        size: 20,
        color: context.colorScheme.onPrimaryContainer,
      ),
      onPressed: onRemove,
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close, size: 20),
      deleteIconColor: context.colorScheme.onPrimaryContainer,
      backgroundColor: context.colorScheme.surface,
      side: BorderSide(color: context.colorScheme.primary),
      shape: const StadiumBorder(),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

/// Slim result line above the list. It scrolls with the list so the fixed
/// header never eats the viewport.
///
/// The line owns the view switch: `Daftar | Peta` sits next to the count it
/// controls, so the user never has to look back up at the header. The count is
/// plain text — it is information, not a control. In map mode the rail is
/// hidden, so [categoryId] adds a compact chip that opens the category picker.
class ExploreResultsBar extends StatelessWidget {
  const ExploreResultsBar({
    super.key,
    required this.count,
    required this.mapMode,
    required this.onViewChanged,
    this.categoryId,
    this.onCategoryPressed,
    this.loading = false,
  });

  final int count;
  final bool mapMode;
  final ValueChanged<bool> onViewChanged;
  final String? categoryId;
  final VoidCallback? onCategoryPressed;

  /// While the first page loads the count is unknown; a skeleton keeps the
  /// line's height so nothing jumps when the number arrives.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final showCategory =
        mapMode && categoryId != null && onCategoryPressed != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.spacingLG,
        AppDimens.spacingMD,
        AppDimens.spacingLG,
        AppDimens.spacingSM,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppDimens.spacingSM,
          runSpacing: AppDimens.spacingSM,
          children: [
            if (showCategory)
              _MapCategoryChip(
                categoryId: categoryId!,
                onPressed: onCategoryPressed!,
              )
            else
              loading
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
            ExploreViewSwitch(mapMode: mapMode, onChanged: onViewChanged),
          ],
        ),
      ),
    );
  }
}

class _MapCategoryChip extends StatelessWidget {
  const _MapCategoryChip({required this.categoryId, required this.onPressed});

  final String categoryId;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = categoryId == 'semua';
    final label = all
        ? context.tr('p03_category_label')
        : context.tr('cat.$categoryId');

    // Material 3 ActionChip: the chip triggers the picker. The trailing caret
    // marks it as a picker rather than a passive label.
    return ActionChip(
      key: const ValueKey('explore.mapCategoryChip'),
      // "Semua" is text-only; the category chip keeps artwork for a real
      // category.
      avatar: all
          ? null
          : ExcludeSemantics(
              child: CategoryIcon(category: categoryId, size: 20),
            ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          Icon(
            Icons.arrow_drop_down,
            size: 20,
            color: context.colorScheme.onPrimaryContainer,
          ),
        ],
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: context.colorScheme.onPrimaryContainer,
      ),
      onPressed: onPressed,
      tooltip: context.tr('p03_category_pick'),
      backgroundColor: context.colorScheme.surface,
      side: BorderSide(color: context.colorScheme.outlineVariant),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
