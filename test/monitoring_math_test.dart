import 'package:blue_track/features/monitoring/domain/monitoring.dart';
import 'package:blue_track/features/monitoring/domain/monitoring_math.dart';
import 'package:flutter_test/flutter_test.dart';

List<MonitoringPoint> _series(List<double> values) => [
  for (var i = 0; i < values.length; i++)
    MonitoringPoint(month: DateTime(2025, 1 + i), value: values[i]),
];

void main() {
  group('monitoringWindow', () {
    test('keeps the newest months, oldest first', () {
      final series = _series([for (var i = 0; i < 24; i++) i.toDouble()]);

      final window = monitoringWindow(series, 6);

      expect(window, hasLength(6));
      expect(window.first.value, 18);
      expect(window.last.value, 23);
      expect(window.first.month.isBefore(window.last.month), isTrue);
    });

    test('returns the whole series when it is shorter than the window', () {
      final series = _series([1, 2, 3]);
      expect(monitoringWindow(series, 12), hasLength(3));
    });

    test('returns an empty list for empty or non-positive requests', () {
      expect(monitoringWindow(const [], 6), isEmpty);
      expect(monitoringWindow(_series([1, 2]), 0), isEmpty);
      expect(monitoringWindow(_series([1, 2]), -3), isEmpty);
    });
  });

  group('monitoringChangeWithinWindow', () {
    test('measures the last reading against the first in the window', () {
      final series = _series([for (var i = 0; i < 10; i++) i.toDouble()]);

      final change = monitoringChangeWithinWindow(
        series,
        months: 3,
        decimals: 1,
      );

      expect(change!.direction, MonitoringTrendDirection.up);
      expect(change.delta, closeTo(2.0, 1e-9));
    });

    test('returns null when the window has fewer than two points', () {
      expect(
        monitoringChangeWithinWindow(_series([1]), months: 6, decimals: 1),
        isNull,
      );
      expect(
        monitoringChangeWithinWindow(const [], months: 6, decimals: 1),
        isNull,
      );
    });
  });

  test('monitoringLatestPoint and monitoringWindowAverage use the window', () {
    final series = _series([for (var i = 1; i <= 24; i++) i.toDouble()]);

    expect(monitoringLatestPoint(series, months: 6)?.value, 24);
    expect(monitoringLatestPoint(series, months: 0), isNull);
    expect(monitoringWindowAverage(series, 6), closeTo(21.5, 1e-9));
    expect(monitoringWindowAverage(const [], 6), isNull);
  });

  test('monitoringFlatEpsilon follows the displayed decimals', () {
    expect(monitoringFlatEpsilon(0), 0.5);
    expect(monitoringFlatEpsilon(1), closeTo(0.05, 1e-12));
    expect(monitoringFlatEpsilon(2), closeTo(0.005, 1e-12));
  });
  test('monitoringBaseline names the month the change starts from', () {
    final series = [
      MonitoringPoint(month: DateTime(2025, 1), value: 1),
      MonitoringPoint(month: DateTime(2025, 3), value: 4),
      MonitoringPoint(month: DateTime(2025, 6), value: 7),
      MonitoringPoint(month: DateTime(2025, 8), value: 9),
    ];

    // Three months means March, June, and August: the first of those is the
    // baseline the card compares against.
    expect(monitoringBaseline(series, months: 3)?.month, DateTime(2025, 3));
    expect(monitoringBaseline(series, months: 3)?.value, 4);
    // A window longer than the series starts at the oldest point.
    expect(monitoringBaseline(series, months: 99)?.month, DateTime(2025, 1));
    expect(monitoringBaseline(const [], months: 6), isNull);
  });
}
