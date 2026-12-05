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

  group('monitoringTrendAgainstPrevious', () {
    test('rises when the selected window beats the previous one', () {
      final series = _series([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);

      final trend = monitoringTrendAgainstPrevious(
        series,
        months: 6,
        decimals: 1,
      );

      expect(trend, isNotNull);
      expect(trend!.direction, MonitoringTrendDirection.up);
      expect(trend.delta, closeTo(6.0, 1e-9));
      expect(trend.signedDelta, 6.0);
      expect(trend.isFlat, isFalse);
    });

    test('falls when the selected window is lower than the previous one', () {
      final series = _series([12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]);

      final trend = monitoringTrendAgainstPrevious(
        series,
        months: 6,
        decimals: 1,
      );

      expect(trend!.direction, MonitoringTrendDirection.down);
      expect(trend.delta, closeTo(6.0, 1e-9));
      expect(trend.signedDelta, -6.0);
    });

    test('is flat when the two windows average the same value', () {
      final trend = monitoringTrendAgainstPrevious(
        _series(List.filled(12, 8.1)),
        months: 6,
        decimals: 2,
      );

      expect(trend!.direction, MonitoringTrendDirection.flat);
      expect(trend.delta, 0);
      expect(trend.signedDelta, 0);
      expect(trend.isFlat, isTrue);
    });

    test('treats a change below the displayed precision as flat', () {
      final tiny = monitoringTrendAgainstPrevious(
        _series([
          8.10,
          8.10,
          8.10,
          8.10,
          8.10,
          8.10,
          8.104,
          8.104,
          8.104,
          8.104,
          8.104,
          8.104,
        ]),
        months: 6,
        decimals: 2,
      );

      expect(tiny!.direction, MonitoringTrendDirection.flat);

      final visible = monitoringTrendAgainstPrevious(
        _series([
          8.10,
          8.10,
          8.10,
          8.10,
          8.10,
          8.10,
          8.106,
          8.106,
          8.106,
          8.106,
          8.106,
          8.106,
        ]),
        months: 6,
        decimals: 2,
      );

      expect(visible!.direction, MonitoringTrendDirection.up);
      expect(visible.delta, closeTo(0.006, 1e-9));
    });

    test('returns null without two full windows', () {
      final series = _series(List.filled(11, 5));

      expect(
        monitoringTrendAgainstPrevious(series, months: 6, decimals: 1),
        isNull,
      );
      expect(
        monitoringTrendAgainstPrevious(series, months: 0, decimals: 1),
        isNull,
      );
      expect(
        monitoringTrendAgainstPrevious(const [], months: 6, decimals: 1),
        isNull,
      );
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
}
