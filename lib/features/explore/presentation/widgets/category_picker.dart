import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/category_icon.dart';

/// Compact category picker for map mode, where the rail is hidden.
///
/// The list keeps the visual rail; the map needs the same single choice in a
/// smaller surface, so this sheet is opened from the result bar's chip.
Future<String?> showCategoryPickerSheet(
  BuildContext context, {
  required List<String> categoryIds,
  required String selectedId,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: context.colorScheme.surface,
  builder: (_) =>
      _CategoryPicker(categoryIds: categoryIds, selectedId: selectedId),
);

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.categoryIds, required this.selectedId});

  final List<String> categoryIds;
  final String selectedId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          key: const ValueKey('explore.categoryPicker'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('p03_category_label'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: categoryIds.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final id = categoryIds[index];
                    return _CategoryTile(
                      key: ValueKey('explore.categoryPicker.$id'),
                      categoryId: id,
                      selected: id == selectedId,
                      onTap: () => Navigator.of(context).pop(id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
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
    final color = CategoryIcons.colorFor(categoryId);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      // "Semua" is text-only; the other categories keep their artwork.
      // No blank leading either, so its label aligns with the sheet edge.
      leading: categoryId == 'semua'
          ? null
          : Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: ExcludeSemantics(
                child: CategoryIcon(
                  category: categoryId,
                  size: 32,
                  color: color,
                ),
              ),
            ),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      trailing: Icon(
        selected ? Icons.check_circle_rounded : Icons.circle_outlined,
        size: 20,
      ),
      selected: selected,
      selectedColor: context.colorScheme.onPrimaryContainer,
      iconColor: selected
          ? context.colorScheme.onPrimaryContainer
          : context.colorScheme.onSurfaceVariant,
      textColor: context.colorScheme.onSurface,
      selectedTileColor: context.colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? context.colorScheme.primary
              : context.colorScheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      onTap: onTap,
    );
  }
}
