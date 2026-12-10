import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/monitoring.dart';

/// Data source for “Pemantauan Laut” (P01).
///
/// A real API implementation can replace [MockMonitoringRepository] later
/// without the page, cards, chart, or information sheet changing. The mock is
/// asset-backed, so it also works in offline mode — the page then shows
/// [OfflineBanner] with the dataset's own refresh time.
abstract interface class MonitoringRepository {
  /// One dataset for the whole page: regions, stations, indicators, and the
  /// time the readings were last refreshed.
  Future<MonitoringData> getMonitoringData();
}

/// Reads `assets/mock/monitoring.json`.
class MockMonitoringRepository implements MonitoringRepository {
  const MockMonitoringRepository({
    this.delay = const Duration(milliseconds: 300),
    this.simulateFailure = false,
  });

  /// Simulated request latency so the skeleton is visible in the demo.
  final Duration delay;

  /// Test/demo switch that forces the error state.
  final bool simulateFailure;

  static const _asset = 'assets/mock/monitoring.json';

  @override
  Future<MonitoringData> getMonitoringData() async {
    await _wait();
    if (simulateFailure) {
      throw StateError('Simulated monitoring-load failure');
    }

    final raw = await rootBundle.loadString(_asset);
    return parseMonitoringData(jsonDecode(raw));
  }

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }
}

/// Parses the monitoring asset into immutable domain models.
///
/// Kept public so repository tests can exercise the mapping without touching
/// the asset bundle, and so a real API adapter can reuse the same schema.
MonitoringData parseMonitoringData(Object? raw) {
  if (raw is! Map<String, dynamic>) {
    throw const FormatException('monitoring.json must be a JSON object');
  }

  final months = [
    for (final month in _list(raw, 'months'))
      DateTime.parse(_string(month, 'months')),
  ];

  final regions = [
    for (final item in _list(raw, 'regions'))
      Region(
        id: _string(_map(item, 'regions')['id'], 'regions.id'),
        name: _string(_map(item, 'regions')['name'], 'regions.name'),
      ),
  ];

  final stations = [
    for (final item in _list(raw, 'stations'))
      Station(
        id: _string(_map(item, 'stations')['id'], 'stations.id'),
        name: _string(_map(item, 'stations')['name'], 'stations.name'),
        regionId: _string(
          _map(item, 'stations')['regionId'],
          'stations.regionId',
        ),
        lastUpdated: DateTime.parse(
          _string(
            _map(item, 'stations')['lastUpdated'],
            'stations.lastUpdated',
          ),
        ),
      ),
  ];

  // Region series are aggregated from the stations, so the groups in the
  // information sheet and the numbers above them can never disagree.
  final stationsByRegion = <String, List<String>>{};
  for (final station in stations) {
    stationsByRegion.putIfAbsent(station.regionId, () => []).add(station.id);
  }

  final indicators = [
    for (final item in _list(raw, 'indicators'))
      _indicator(_map(item, 'indicators'), months, stationsByRegion),
  ];

  return MonitoringData(
    regions: List.unmodifiable(regions),
    stations: List.unmodifiable(stations),
    indicators: List.unmodifiable(indicators),
    updatedAt: DateTime.parse(_string(raw['updatedAt'], 'updatedAt')),
  );
}

MonitoringIndicator _indicator(
  Map<String, dynamic> raw,
  List<DateTime> months,
  Map<String, List<String>> stationsByRegion,
) {
  final id = _string(raw['id'], 'indicators.id');

  final statuses = <String, MonitoringStatus>{};
  final statusByRegion = _map(raw['statusByRegion'], '$id.statusByRegion');
  statusByRegion.forEach((regionId, value) {
    statuses[regionId] = _status(
      _string(value, '$id.statusByRegion.$regionId'),
    );
  });

  final perStation = <String, List<double>>{};
  final seriesByStation = _map(raw['seriesByStation'], '$id.seriesByStation');
  seriesByStation.forEach((stationId, values) {
    perStation[stationId] = _values(values);
  });

  final series = <String, List<MonitoringPoint>>{};
  stationsByRegion.forEach((regionId, stationIds) {
    final averaged = _average(perStation, stationIds);
    if (averaged.isEmpty) return;
    series[regionId] = _series(id, regionId, months, averaged);
  });

  return MonitoringIndicator(
    id: id,
    nameKey: _string(raw['name'], '$id.name'),
    unit: _string(raw['unit'] ?? '', '$id.unit'),
    type: _type(_string(raw['type'], '$id.type')),
    decimals: _int(raw['decimals'], '$id.decimals'),
    seriesByRegion: Map.unmodifiable(series),
    statusByRegion: Map.unmodifiable(statuses),
  );
}

/// A region reads as the mean of its stations' readings.
///
/// Stations that did not report a month are left out of that month's mean, so
/// one silent station lowers nobody's average. Accepts negative numbers because
/// a real indicator could carry one; validation is left to the API.
List<double> _average(Map<String, List<double>> perStation, List<String> ids) {
  var months = 0;
  for (final id in ids) {
    final values = perStation[id];
    if (values != null && values.length > months) months = values.length;
  }

  final readings = <double>[];
  for (var month = 0; month < months; month++) {
    final mean = _meanAt(perStation, ids, month);
    if (mean != null) readings.add(mean);
  }
  return List.unmodifiable(readings);
}

/// The stations that reported [month] averaged together, or null when none
/// did.
double? _meanAt(
  Map<String, List<double>> perStation,
  List<String> ids,
  int month,
) {
  var sum = 0.0;
  var count = 0;
  for (final id in ids) {
    final values = perStation[id];
    if (values == null || month >= values.length) continue;
    sum += values[month];
    count++;
  }
  return count == 0 ? null : sum / count;
}

/// Pairs each month with its reading, oldest first.
///
/// The short length wins when the array and the month list disagree, so one
/// incomplete sample degrades to a shorter window rather than throwing the
/// whole page away. TODO(monitoring): validate the length server-side once the
/// real API exists.
List<MonitoringPoint> _series(
  String indicatorId,
  String regionId,
  List<DateTime> months,
  List<double> values,
) {
  final length = months.length < values.length ? months.length : values.length;
  return List.unmodifiable([
    for (var i = 0; i < length; i++)
      MonitoringPoint(month: months[i], value: values[i]),
  ]);
}

MonitoringStatus _status(String value) {
  for (final status in MonitoringStatus.values) {
    if (status.name == value) return status;
  }
  throw FormatException('Unknown monitoring status: $value');
}

MonitoringIndicatorType _type(String value) {
  for (final type in MonitoringIndicatorType.values) {
    if (type.name == value) return type;
  }
  throw FormatException('Unknown monitoring type: $value');
}

List<dynamic> _list(Map<String, dynamic> raw, String key) {
  final value = raw[key];
  if (value is List) return value;
  throw FormatException('Expected "$key" to be a JSON array');
}

List<double> _values(Object? raw) {
  if (raw is! List) throw const FormatException('Expected an array of values');
  return [
    for (final value in raw)
      if (value is num)
        value.toDouble()
      else
        throw FormatException('Expected a number, got $value'),
  ];
}

Map<String, dynamic> _map(Object? raw, String path) {
  if (raw is Map<String, dynamic>) return raw;
  throw FormatException('Expected an object at $path');
}

String _string(Object? raw, String path) {
  if (raw is String) return raw;
  throw FormatException('Expected a string at $path');
}

int _int(Object? raw, String path) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  throw FormatException('Expected an integer at $path');
}
