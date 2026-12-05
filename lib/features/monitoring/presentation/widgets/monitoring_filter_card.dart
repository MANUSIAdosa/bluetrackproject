import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/monitoring.dart';

/// Region + period filter for “Pemantauan Laut”.
///
/// The dropdown and the segmented button only call back with a new value; the
/// page keeps the selection state, so a rebuild never resets the filter. The
/// period control sits in a horizontal scroll view: at 200% text scale three
/// segments no longer fit 360dp, and clipping is better than an overflow.
class MonitoringFilterCard extends StatelessWidget {
  const MonitoringFilterCard({
    super.key,
    required this.regions,
    required this.regionId,
    required this.range,
    required this.onRegionChanged,
    required this.onRangeChanged,
    required this.onReset,
  });

  final List<Region> regions;
  final String regionId;
  final MonitoringRange range;
  final ValueChanged<String> onRegionChanged;
  final ValueChanged<MonitoringRange> onRangeChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('monitoring_filterTitle'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppDimens.gap),
            Semantics(
              label: context.tr('monitoring_filterRegion'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('monitoring_filterRegion'),
                    style: labelStyle,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const ValueKey('monitoring.region'),
                        value: regionId,
                        isExpanded: true,
                        items: [
                          for (final region in regions)
                            DropdownMenuItem<String>(
                              value: region.id,
                              child: Text(
                                region.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) onRegionChanged(value);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.gap),
            Text(context.tr('monitoring_filterPeriod'), style: labelStyle),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<MonitoringRange>(
                key: const ValueKey('monitoring.range'),
                showSelectedIcon: false,
                segments: [
                  for (final option in MonitoringRange.values)
                    ButtonSegment<MonitoringRange>(
                      value: option,
                      label: Text(
                        context.tr(option.labelKey),
                        key: ValueKey('monitoring.range.${option.name}'),
                      ),
                    ),
                ],
                selected: {range},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) return;
                  onRangeChanged(selection.first);
                },
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const ValueKey('monitoring.reset'),
                onPressed: onReset,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(context.tr('monitoring_reset')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
