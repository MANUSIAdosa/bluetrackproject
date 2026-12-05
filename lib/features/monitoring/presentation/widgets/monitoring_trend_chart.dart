import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/monitoring.dart';
import '../../domain/monitoring_math.dart';
import '../monitoring_format.dart';

/// Monthly trend for the selected indicator, region, and period (P01 step 2).
///
/// The chart only draws [monitoringWindow]: a line for continuous readings and
/// a bar chart for density. Under it, [MonitoringFormat.summary] states the
/// change inside the same window, so “dalam {n} bulan terakhir” always matches
/// the points on screen. Changing the filter or card updates the chart in the
/// same frame, with no page navigation and no scrolling.
class MonitoringTrendChart extends StatelessWidget {
  const MonitoringTrendChart({
    super.key,
    required this.indicator,
    required this.region,
    required this.range,
  });

  final MonitoringIndicator indicator;
  final Region region;
  final MonitoringRange range;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    final series = indicator.seriesFor(region.id);
    final window = monitoringWindow(series, range.months);
    final name = context.tr(indicator.nameKey);
    final change = monitoringChangeWithinWindow(
      series,
      months: range.months,
      decimals: indicator.decimals,
    );
    final changeValue = change == null
        ? ''
        : MonitoringFormat.valueWithUnit(
            change.delta,
            decimals: indicator.decimals,
            unit: indicator.unit,
            lang: lang,
          );
    final summary = MonitoringFormat.summary(
      l10n,
      indicatorName: name,
      trend: change,
      valueWithUnit: changeValue,
      months: range.months,
      regionName: region.name,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('monitoring_chart_title', {'indicator': name}),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('monitoring_chart_subtitle', {
                'months': '${range.months}',
                'region': region.name,
              }),
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            if (indicator.unit.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                context.tr('monitoring_chart_unit', {'unit': indicator.unit}),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppDimens.gap),
            if (window.length < 2)
              SizedBox(
                height: 220,
                child: EmptyState(
                  key: const ValueKey('monitoring-chart-empty'),
                  icon: Icons.show_chart,
                  message: context.tr('monitoring_chart_empty'),
                ),
              )
            else ...[
              Semantics(
                container: true,
                label: MonitoringFormat.chartSemantics(
                  l10n,
                  indicatorName: name,
                  regionName: region.name,
                  months: range.months,
                ),
                child: SizedBox(
                  key: const ValueKey('monitoring-chart'),
                  height: 220,
                  child: _chart(context, lang, window),
                ),
              ),
              const SizedBox(height: AppDimens.gap),
              Semantics(
                label: summary,
                excludeSemantics: true,
                child: Text(
                  summary,
                  key: const ValueKey('monitoring-summary'),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chart(
    BuildContext context,
    String lang,
    List<MonitoringPoint> window,
  ) {
    final values = [for (final point in window) point.value];
    final maxValue = values.reduce(math.max);
    final minValue = values.reduce(math.min);
    final isBar = indicator.type == MonitoringIndicatorType.bar;

    final double minY;
    final double maxY;
    if (isBar) {
      minY = 0;
      maxY = maxValue <= 0 ? 1 : maxValue * 1.2;
    } else if ((maxValue - minValue).abs() < 1e-9) {
      minY = minValue - 1;
      maxY = maxValue + 1;
    } else {
      final padding = (maxValue - minValue) * 0.15;
      minY = minValue - padding;
      maxY = maxValue + padding;
    }

    final data = _ChartLayout(
      indicator: indicator,
      window: window,
      lang: lang,
      minY: minY,
      maxY: maxY,
      isBar: isBar,
    );
    final duration = const Duration(milliseconds: 240);

    return isBar
        ? BarChart(data.barData(context), duration: duration)
        : LineChart(data.lineData(context), duration: duration);
  }
}

/// Shared axis + tooltip setup for both chart types.
class _ChartLayout {
  const _ChartLayout({
    required this.indicator,
    required this.window,
    required this.lang,
    required this.minY,
    required this.maxY,
    required this.isBar,
  });

  final MonitoringIndicator indicator;
  final List<MonitoringPoint> window;
  final String lang;
  final double minY;
  final double maxY;
  final bool isBar;

  /// Rounded 1–2–5 step so the y-axis keeps ~4 intervals without ever
  /// printing the same label twice (a raw /4 split can land on 0.05 while the
  /// labels only carry one decimal).
  double get _interval {
    final raw = (maxY - minY) / 4;
    if (raw <= 0) return 0.1;
    final exponent = (math.log(raw) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = raw / magnitude;
    final factor = normalized <= 1
        ? 1.0
        : normalized <= 2
        ? 2.0
        : normalized <= 5
        ? 5.0
        : 10.0;
    return factor * magnitude;
  }

  /// Axis bounds snapped to whole [_interval] steps so labels like 28,57 and
  /// 28,60 can never round to the same word at one decimal.
  double get _axisMin =>
      (_interval <= 0) ? minY : (minY / _interval - 1e-9).floor() * _interval;

  double get _axisMax =>
      (_interval <= 0) ? maxY : (maxY / _interval + 1e-9).ceil() * _interval;

  /// Decimals needed to tell the chosen step apart; never fewer than the
  /// indicator itself displays.
  int get _axisDecimals {
    var decimals = indicator.decimals;
    while (decimals < 4 && _interval * math.pow(10, decimals).toDouble() < 1) {
      decimals++;
    }
    return decimals;
  }

  FlTitlesData _titles(BuildContext context) {
    // Twelve month labels collide on a 360dp screen, so keep every other one.
    final labelInterval = window.length <= 6 ? 1 : 2;
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: _interval,
          reservedSize: 40,
          getTitlesWidget: (value, meta) {
            return SideTitleWidget(
              meta: meta,
              space: 6,
              child: Text(
                MonitoringFormat.number(
                  value,
                  decimals: _axisDecimals,
                  lang: lang,
                ),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 1,
          reservedSize: 28,
          getTitlesWidget: (value, meta) {
            final index = value.round();
            if (index < 0 || index >= window.length) {
              return const SizedBox.shrink();
            }
            // Keep every label on short windows, every other one on twelve
            // months, but never drop the newest month.
            final keep =
                index % labelInterval == 0 || index == window.length - 1;
            if (labelInterval > 1 && !keep) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 6,
              child: Text(
                MonitoringFormat.monthShort(window[index].month, lang),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  FlGridData _grid() => FlGridData(
    show: true,
    drawVerticalLine: false,
    horizontalInterval: _interval,
    getDrawingHorizontalLine: (value) => const FlLine(
      color: AppColors.border,
      strokeWidth: 1,
      dashArray: [4, 4],
    ),
  );

  String _monthLabel(MonitoringPoint point) =>
      MonitoringFormat.monthYear(point.month, lang);

  LineChartData lineData(BuildContext context) {
    return LineChartData(
      minX: 0,
      maxX: (window.length - 1).toDouble(),
      minY: _axisMin,
      maxY: _axisMax,
      clipData: const FlClipData.none(),
      gridData: _grid(),
      borderData: FlBorderData(show: false),
      titlesData: _titles(context),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => AppColors.oceanDeep,
          tooltipBorderRadius: BorderRadius.circular(8),
          getTooltipItems: (spots) => [
            for (final spot in spots)
              LineTooltipItem(
                context.tr('monitoring_chart_tooltip', {
                  'month': _monthLabel(window[spot.x.round()]),
                  'value': MonitoringFormat.valueWithUnit(
                    window[spot.x.round()].value,
                    decimals: indicator.decimals,
                    unit: indicator.unit,
                    lang: lang,
                  ),
                }),
                const TextStyle(
                  color: AppColors.surface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < window.length; i++)
              FlSpot(i.toDouble(), window[i].value),
          ],
          isCurved: false,
          color: AppColors.ocean,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.ocean,
                  strokeWidth: 2,
                  strokeColor: AppColors.surface,
                ),
          ),
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.ocean.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }

  BarChartData barData(BuildContext context) {
    final rodWidth = window.length > 6 ? 8.0 : 14.0;
    return BarChartData(
      minY: _axisMin,
      maxY: _axisMax,
      alignment: BarChartAlignment.spaceAround,
      gridData: _grid(),
      borderData: FlBorderData(show: false),
      titlesData: _titles(context),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => AppColors.oceanDeep,
          tooltipBorderRadius: BorderRadius.circular(8),
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final point = window[group.x];
            return BarTooltipItem(
              context.tr('monitoring_chart_tooltip', {
                'month': _monthLabel(point),
                'value': MonitoringFormat.valueWithUnit(
                  point.value,
                  decimals: indicator.decimals,
                  unit: indicator.unit,
                  lang: lang,
                ),
              }),
              const TextStyle(
                color: AppColors.surface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            );
          },
        ),
      ),
      barGroups: [
        for (var i = 0; i < window.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: window[i].value,
                width: rodWidth,
                color: AppColors.ocean,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
