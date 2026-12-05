import 'dart:math' as math;

import 'monitoring.dart';

/// Pure trend maths for P01, kept apart from the widgets so the behaviour in
/// “Selesai kalau” can be tested without pumping a frame.
///
/// Two questions are answered separately on purpose:
/// - [monitoringTrendAgainstPrevious] compares the selected window with the
///   window right before it, matching “dibanding periode sebelumnya” on a card.
/// - [monitoringChangeWithinWindow] compares the last and first reading inside
///   the selected window, matching “dalam {n} bulan terakhir” in the summary.
///
/// TODO(monitoring): confirm the exact wording rule with the product owner;
/// the two sentences above are the ones documented in the period brief.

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

/// Change between the selected window and the equally long window before it.
///
/// Returns null when the series cannot provide two full windows, so the page
/// can fall back to “tanpa pembanding” instead of inventing a baseline.
MonitoringTrend? monitoringTrendAgainstPrevious(
  List<MonitoringPoint> series, {
  required int months,
  required int decimals,
}) {
  if (months <= 0 || series.length < months * 2) return null;

  final current = series.sublist(series.length - months);
  final previous = series.sublist(
    series.length - months * 2,
    series.length - months,
  );
  return _trend(_mean(current) - _mean(previous), decimals);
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
