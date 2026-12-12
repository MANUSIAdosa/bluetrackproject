import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/coral_icon.dart';
import '../../domain/monitoring.dart';
import '../../domain/monitoring_math.dart';
import '../monitoring_format.dart';
import 'monitoring_status_badge.dart';

/// One selectable indicator row in the monitoring summary list.
///
/// The row owns its own window maths through [monitoringChangeWithinWindow]
/// so the number, trend, and status always describe the same window. Selection
/// is a tint, a fixed check on the leading icon, and a semantics selected flag;
/// none of those changes the row height or the position of its neighbours.
///
/// A two-line layout keeps the five long Indonesian names readable while the
/// chart directly below stays in the same viewport. The compact trend is
/// intentionally short; the full sentence lives in the chart summary and in
/// the spoken label. At 140% text scale and above the row drops the compact
/// trend and moves value + status under the name, so neither the name nor the
/// status ellipsizes.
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
    _ => Icons.waves_rounded,
  };

  /// Coral cover uses a branching coral instead of a foliage glyph, because a
  /// leaf reads as "plants" rather than the reef surface this indicator
  /// measures.
  ///
  /// The coral artwork fills its canvas edge to edge, while Material glyphs
  /// keep a margin inside theirs, so it is drawn a touch smaller to sit at the
  /// same optical weight as the icons around it.
  static const double _coralOpticalScale = 0.95;

  static Widget glyphFor(String indicatorId, double size, Color color) =>
      indicatorId == 'coral_cover'
      ? CoralIcon(size: size * _coralOpticalScale, color: color)
      : Icon(iconFor(indicatorId), size: size, color: color);

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final series = indicator.seriesFor(region.id);
    final window = monitoringWindow(series, range.months);
    final latest = window.isEmpty ? null : window.last;
    final trend = monitoringChangeWithinWindow(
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
    final trendValue = trend == null
        ? null
        : MonitoringFormat.valueWithUnit(
            trend.delta,
            decimals: indicator.decimals,
            unit: indicator.unit,
            lang: lang,
          );
    final trendText = trend == null
        ? null
        : MonitoringFormat.trendLabel(
            AppLocalizations.of(context),
            trend,
            valueWithUnit: trendValue!,
            months: range.months,
          );
    // The change runs from the first month of the selected period, so the row
    // names that month: “Naik 0,2 °C sejak Jun 2026” cannot be read as an
    // average over the period.
    final baseline = monitoringBaseline(series, months: range.months);
    final baselineMonth = baseline == null
        ? null
        : MonitoringFormat.monthYear(baseline.month, lang);
    final compactTrend = trend == null || baselineMonth == null
        ? null
        : switch (trend.direction) {
            MonitoringTrendDirection.up => context.tr(
              'monitoring_trendShortUp',
              {'value': trendValue!, 'month': baselineMonth},
            ),
            MonitoringTrendDirection.down => context.tr(
              'monitoring_trendShortDown',
              {'value': trendValue!, 'month': baselineMonth},
            ),
            MonitoringTrendDirection.flat => context.tr(
              'monitoring_trendShortFlat',
              {'month': baselineMonth},
            ),
          };
    final statusLabel = status == null
        ? null
        : MonitoringStatusBadge.labelFor(context, status);
    final selectedLabel = context.tr('monitoring_selected');
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.4;

    final semanticsLabel = [
      name,
      valueText,
      ?trendText,
      if (statusLabel != null)
        context.tr('monitoring_statusSemantic', {'status': statusLabel}),
      if (selected) selectedLabel,
    ].join('. ');

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? AppColors.ocean.withValues(alpha: 0.06)
            : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.spacingMD,
                vertical: 10,
              ),
              child: Row(
                crossAxisAlignment: largeText
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.ocean.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: glyphFor(indicator.id, 19, AppColors.oceanDeep),
                      ),
                      if (selected)
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.ocean,
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.check_circle,
                              size: 12,
                              color: AppColors.oceanDeep,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppDimens.spacingMD),
                  Expanded(
                    child: largeText
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 200,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      valueText,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (status != null) ...[
                                const SizedBox(height: 4),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: MonitoringStatusBadge(status: status),
                                ),
                              ],
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.3,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (compactTrend != null) ...[
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(
                                      _trendIcon(trend!.direction),
                                      size: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        compactTrend,
                                        // Two lines so a long unit never eats the
                                        // month the trend is measured from.
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.3,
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
                  if (!largeText) ...[
                    const SizedBox(width: AppDimens.spacingSM),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 112),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              valueText,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 20,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (status != null) ...[
                          const SizedBox(height: 3),
                          MonitoringStatusBadge(status: status),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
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
