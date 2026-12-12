import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_segmented_button_style.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/monitoring.dart';

/// Compact, fixed region + period filter for “Pemantauan Laut”.
///
/// The bar stays under the app bar while the indicator list and chart scroll,
/// so changing a period never requires losing the chart. The page owns the
/// selection; this widget only reports changes.
///
/// At 140% text scale and above the two controls stack. The segmented period
/// becomes a wrapping choice-chip row, because three segments cannot keep
/// “3 bln / 6 bln / 12 bln” readable in one 358dp line at that size.
class MonitoringFilterBar extends StatelessWidget {
  const MonitoringFilterBar({
    super.key,
    required this.regions,
    required this.regionId,
    required this.range,
    required this.updatedAt,
    required this.onRegionChanged,
    required this.onRangeChanged,
  });

  final List<Region> regions;
  final String regionId;
  final MonitoringRange range;
  final DateTime updatedAt;
  final ValueChanged<String> onRegionChanged;
  final ValueChanged<MonitoringRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final region = regions.firstWhere(
      (item) => item.id == regionId,
      orElse: () => regions.first,
    );
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.4;
    final labelStyle = const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
    );

    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            10,
            AppDimens.padding,
            12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: largeText
                ? [
                    Text(
                      context.tr('monitoring_filterRegion'),
                      style: labelStyle,
                    ),
                    const SizedBox(height: 4),
                    _regionButton(context, region),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('monitoring_filterPeriod'),
                      style: labelStyle,
                    ),
                    const SizedBox(height: 4),
                    _rangeChips(context),
                    const SizedBox(height: 10),
                    _meta(context, lang, largeText: true),
                  ]
                : [
                    Row(
                      children: [
                        Text(
                          context.tr('monitoring_filterRegion'),
                          style: labelStyle,
                        ),
                        const SizedBox(width: AppDimens.spacingSM),
                        Expanded(child: _regionButton(context, region)),
                      ],
                    ),
                    const SizedBox(height: AppDimens.spacingSM),
                    Row(
                      children: [
                        Text(
                          context.tr('monitoring_filterPeriod'),
                          style: labelStyle,
                        ),
                        const SizedBox(width: AppDimens.spacingSM),
                        Expanded(child: _rangeSegments(context)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _meta(context, lang, largeText: false),
                  ],
          ),
        ),
      ),
    );
  }

  Widget _regionButton(BuildContext context, Region region) {
    return _RegionDropdown(
      regions: regions,
      regionId: region.id,
      onChanged: onRegionChanged,
    );
  }

  Widget _rangeSegments(BuildContext context) {
    return SegmentedButton<MonitoringRange>(
      key: const ValueKey('monitoring.range'),
      expandedInsets: EdgeInsets.zero,
      style: buildAppSegmentedButtonStyle(context),
      segments: [
        for (final option in MonitoringRange.values)
          ButtonSegment<MonitoringRange>(
            value: option,
            label: Text(
              context.tr(option.labelKey),
              key: ValueKey('monitoring.range.${option.name}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      selected: {range},
      onSelectionChanged: (selection) {
        if (selection.isEmpty) return;
        onRangeChanged(selection.first);
      },
    );
  }

  Widget _rangeChips(BuildContext context) {
    return Wrap(
      key: const ValueKey('monitoring.range'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in MonitoringRange.values)
          ChoiceChip(
            key: ValueKey('monitoring.range.${option.name}'),
            label: Text(context.tr(option.labelKey)),
            selected: option == range,
            showCheckmark: true,
            checkmarkColor: AppColors.oceanDeep,
            selectedColor: AppColors.ocean.withValues(alpha: 0.12),
            side: BorderSide(
              color: option == range ? AppColors.ocean : AppColors.border,
            ),
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            onSelected: (_) => onRangeChanged(option),
          ),
      ],
    );
  }

  Widget _meta(BuildContext context, String lang, {required bool largeText}) {
    final freshness = Row(
      children: [
        const Icon(
          Icons.schedule_rounded,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: AppDimens.spacingXS),
        Expanded(
          child: Text(
            context.tr('monitoring_freshness', {
              'date': Formatters.date(updatedAt, lang),
            }),
            maxLines: largeText ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              height: 1.3,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          freshness,
          const SizedBox(height: 6),
          const Align(
            alignment: Alignment.centerRight,
            child: _SampleDataBadge(),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: freshness),
        const SizedBox(width: AppDimens.spacingSM),
        const _SampleDataBadge(),
      ],
    );
  }
}

class _SampleDataBadge extends StatelessWidget {
  const _SampleDataBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.tr('monitoring_sampleData'),
        style: const TextStyle(
          fontSize: 11,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Region picker drawn as a single bordered field.
///
/// The location icon, the region name, and the arrow share one row inside the
/// border so the control never reads as a box inside a box. The menu opens
/// below the field at the field width and marks the region in use.
class _RegionDropdown extends StatefulWidget {
  const _RegionDropdown({
    required this.regions,
    required this.regionId,
    required this.onChanged,
  });

  final List<Region> regions;
  final String regionId;
  final ValueChanged<String> onChanged;

  @override
  State<_RegionDropdown> createState() => _RegionDropdownState();
}

class _RegionDropdownState extends State<_RegionDropdown> {
  final MenuController _menu = MenuController();

  static const double _arrowWidth = 30;

  String get _label {
    return widget.regions
        .firstWhere(
          (item) => item.id == widget.regionId,
          orElse: () => widget.regions.first,
        )
        .name;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fieldWidth = constraints.maxWidth - _arrowWidth;
        return MenuAnchor(
          controller: _menu,
          alignmentOffset: const Offset(0, 6),
          style: MenuStyle(
            elevation: const WidgetStatePropertyAll(0),
            minimumSize: WidgetStatePropertyAll(Size(fieldWidth, 0)),
            backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
            side: const WidgetStatePropertyAll(
              BorderSide(color: AppColors.border),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(vertical: 6),
            ),
          ),
          menuChildren: [
            for (final option in widget.regions)
              SizedBox(
                width: fieldWidth,
                child: MenuItemButton(
                  onPressed: () => widget.onChanged(option.id),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          option.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        ),
                      ),
                      if (option.id == widget.regionId)
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.oceanDeep,
                        ),
                    ],
                  ),
                ),
              ),
          ],
          builder: (context, controller, child) {
            return InkWell(
              key: const ValueKey('monitoring.region'),
              borderRadius: BorderRadius.circular(12),
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              child: SizedBox(
                width: fieldWidth,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppColors.oceanDeep,
                        ),
                        const SizedBox(width: AppDimens.spacingSM),
                        Expanded(
                          child: Text(
                            _label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
