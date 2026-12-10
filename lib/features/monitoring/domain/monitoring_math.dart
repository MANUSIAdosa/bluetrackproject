import 'dart:math' as math;

import 'monitoring.dart';

/// Pure trend maths for P01, kept apart from the widgets so the behaviour in
/// “Selesai kalau” can be tested without pumping a frame.
///
/// [monitoringChangeWithinWindow] compares the last and first reading inside
/// the selected window. The same value feeds the card and the chart summary so
/// both describe one span with one baseline.

/// The newest [months] points, oldest first. Returns fewer points when the
/// series is shorter, and never throws on an empty series.
List<MonitoringPoint> monitoringWindow(
  List<MonitoringPoint> series,
  int months,
) {
  if (series.isEmpty || months <= 0) return const [];
  final start = series.length > months ? series.length - months : 0;
  return List.unmodifiable(series.sublist(start));
}

/// Change between the first and last reading of the selected window.
MonitoringTrend? monitoringChangeWithinWindow(
  List<MonitoringPoint> series, {
  required int months,
  required int decimals,
}) {
  final window = monitoringWindow(series, months);
  if (window.length < 2) return null;
  return _trend(window.last.value - window.first.value, decimals);
}

/// The first point of the selected window: the reading a change is measured
/// from, so the card can name the month instead of leaving “Naik 0,2 °C”
/// open to being read as a period average.
MonitoringPoint? monitoringBaseline(
  List<MonitoringPoint> series, {
  required int months,
}) {
  final window = monitoringWindow(series, months);
  return window.isEmpty ? null : window.first;
}

/// The newest reading of the selected window, or null when it is empty.
MonitoringPoint? monitoringLatestPoint(
  List<MonitoringPoint> series, {
  required int months,
}) {
  final window = monitoringWindow(series, months);
  return window.isEmpty ? null : window.last;
}

/// Average of the selected window, used by the summary fallbacks.
double? monitoringWindowAverage(List<MonitoringPoint> series, int months) {
  final window = monitoringWindow(series, months);
  if (window.isEmpty) return null;
  return _mean(window);
}

/// Half of the smallest displayed unit: a change smaller than this would
/// render as “0”, so it is treated as flat instead of up/down.
double monitoringFlatEpsilon(int decimals) =>
    math.pow(10, -decimals).toDouble() / 2;

MonitoringTrend _trend(double delta, int decimals) {
  if (delta.abs() < monitoringFlatEpsilon(decimals)) {
    return const MonitoringTrend(
      direction: MonitoringTrendDirection.flat,
      delta: 0,
    );
  }
  return MonitoringTrend(
    direction: delta > 0
        ? MonitoringTrendDirection.up
        : MonitoringTrendDirection.down,
    delta: delta.abs(),
  );
}

double _mean(List<MonitoringPoint> points) {
  var total = 0.0;
  for (final point in points) {
    total += point.value;
  }
  return total / points.length;
}
