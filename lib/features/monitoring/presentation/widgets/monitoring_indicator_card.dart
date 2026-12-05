import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/monitoring.dart';
import '../../domain/monitoring_math.dart';
import '../monitoring_format.dart';
import 'monitoring_status_badge.dart';

/// One of the five indicator cards in the 2-column grid.
///
/// The card owns its own window maths through [monitoringTrendAgainstPrevious]
/// so the number, trend sentence, and status always describe the same window.
/// Selection is a thick border plus a [Icons.check_circle] marker (never colour
/// alone), and the whole card is one semantics node that reads name, latest
/// value, trend, and status.
class MonitoringIndicatorCard extends StatelessWidget {
  const MonitoringIndicatorCard({
    super.key,
    required this.indicator,
    required this.region,
    required this.range,
    required this.selected,
    required this.onTap,
  });

  final MonitoringIndicator indicator;
  final Region region;
  final MonitoringRange range;
  final bool selected;
  final VoidCallback onTap;

  static IconData iconFor(String indicatorId) => switch (indicatorId) {
    'sea_surface_temperature' => Icons.thermostat_rounded,
    'coral_bleaching_risk' => Icons.wb_sunny_outlined,
    'sea_water_ph' => Icons.science_outlined,
    'waste_density' => Icons.delete_outline,
    'coral_cover' => Icons.eco_outlined,
    _ => Icons.waves_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final series = indicator.seriesFor(region.id);
    final window = monitoringWindow(series, range.months);
    final latest = window.isEmpty ? null : window.last;
    final trend = monitoringTrendAgainstPrevious(
      series,
      months: range.months,
      decimals: indicator.decimals,
    );
    final status = indicator.statusFor(region.id);
    final name = context.tr(indicator.nameKey);
    final valueText = latest == null
        ? context.tr('monitoring_valueUnknown')
        : MonitoringFormat.valueWithUnit(
            latest.value,
            decimals: indicator.decimals,
            unit: indicator.unit,
            lang: lang,
          );
    final trendText = trend == null
        ? null
        : MonitoringFormat.trendLabel(
            AppLocalizations.of(context),
            trend,
            valueWithUnit: MonitoringFormat.valueWithUnit(
              trend.delta,
              decimals: indicator.decimals,
              unit: indicator.unit,
              lang: lang,
            ),
          );
    final statusLabel = status == null
        ? null
        : MonitoringStatusBadge.labelFor(context, status);
    final selectedLabel = context.tr('monitoring_selected');

    final semanticsLabel = [
      name,
      valueText,
      ?trendText,
      if (statusLabel != null)
        context.tr('monitoring_statusSemantic', {'status': statusLabel}),
      if (selected) selectedLabel,
    ].join('. ');

    final borderRadius = BorderRadius.circular(AppDimens.cardRadius);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? AppColors.ocean.withValues(alpha: 0.06)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: selected ? AppColors.ocean : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.ocean.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        iconFor(indicator.id),
                        size: 18,
                        color: AppColors.ocean,
                      ),
                    ),
                    if (status != null) MonitoringStatusBadge(status: status),
                    if (selected)
                      Semantics(
                        label: selectedLabel,
                        child: const Icon(
                          Icons.check_circle,
                          size: 20,
                          color: AppColors.ocean,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  valueText,
                  style: const TextStyle(
                    fontSize: 24,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (trendText != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          _trendIcon(trend!.direction),
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          trendText,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: AppColors.textSecondary,
                          ),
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
    );
  }

  static IconData _trendIcon(MonitoringTrendDirection direction) =>
      switch (direction) {
        MonitoringTrendDirection.up => Icons.arrow_upward_rounded,
        MonitoringTrendDirection.down => Icons.arrow_downward_rounded,
        MonitoringTrendDirection.flat => Icons.trending_flat_rounded,
      };
}
