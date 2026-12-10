import 'dart:convert';

import 'package:blue_track/features/monitoring/data/monitoring_repository.dart';
import 'package:blue_track/features/monitoring/domain/monitoring.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _rawData() => {
  'updatedAt': '2026-11-12',
  'months': ['2026-09-01', '2026-10-01', '2026-11-01'],
  'regions': [
    {'id': 'r1', 'name': 'Wilayah A'},
    {'id': 'r2', 'name': 'Wilayah B'},
  ],
  'stations': [
    {
      'id': 'st-01',
      'name': 'Stasiun Satu',
      'regionId': 'r1',
      'lastUpdated': '2026-11-10T08:30:00',
    },
    {
      'id': 'st-02',
      'name': 'Stasiun Dua',
      'regionId': 'r2',
      'lastUpdated': '2026-11-11T09:00:00',
    },
  ],
  'indicators': [
    {
      'id': 'sea_surface_temperature',
      'name': 'monitoring_indicator_sst',
      'unit': '°C',
      'type': 'line',
      'decimals': 1,
      'statusByRegion': {'r1': 'waspada', 'r2': 'baik'},
      'seriesByStation': {
        'st-01': [27.8, 27.9, 28.0],
        'st-02': [26.5, 26.6, 26.7],
      },
    },
    {
      'id': 'waste_density',
      'name': 'monitoring_indicator_waste',
      'unit': 'kg/m²',
      'type': 'bar',
      'decimals': 2,
      'statusByRegion': {'r1': 'kritis', 'r2': 'baik'},
      'seriesByStation': {
        'st-01': [1.2, 1.35, 1.5],
        'st-02': [0.4, 0.35, 0.3],
      },
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parseMonitoringData maps the documented asset schema', () {
    final data = parseMonitoringData(_rawData());

    expect(data.updatedAt, DateTime(2026, 11, 12));
    expect(data.regions.map((r) => r.id), ['r1', 'r2']);
    expect(data.regionById('r2')?.name, 'Wilayah B');
    expect(data.regionById('missing'), isNull);

    expect(data.stations, hasLength(2));
    expect(data.stations.first.lastUpdated, DateTime(2026, 11, 10, 8, 30));
    expect(data.stationsInRegion('r1').map((s) => s.name), ['Stasiun Satu']);

    expect(data.indicators, hasLength(2));
    final sst = data.indicatorById('sea_surface_temperature');
    expect(sst, isNotNull);
    expect(sst!.nameKey, 'monitoring_indicator_sst');
    expect(sst.unit, '°C');
    expect(sst.type, MonitoringIndicatorType.line);
    expect(sst.decimals, 1);
    expect(sst.statusFor('r1'), MonitoringStatus.waspada);
    expect(sst.statusFor('missing'), isNull);
    expect(sst.seriesFor('r1'), hasLength(3));
    expect(sst.seriesFor('r1').first.month, DateTime(2026, 9, 1));
    expect(sst.seriesFor('r1').last.value, 28.0);
    expect(sst.seriesFor('missing'), isEmpty);

    final waste = data.indicatorById('waste_density');
    expect(waste!.type, MonitoringIndicatorType.bar);
    expect(waste.decimals, 2);
    expect(waste.statusFor('r1'), MonitoringStatus.kritis);
  });

  test('parseMonitoringData keeps the shorter side of a short series', () {
    final raw = _rawData();
    final indicators = raw['indicators'] as List<dynamic>;
    final sst = indicators.first as Map<String, dynamic>;
    sst['seriesByStation'] = {
      'st-01': [27.8, 27.9],
      'st-02': [26.5],
    };

    final data = parseMonitoringData(raw);

    expect(data.indicators.first.seriesFor('r1'), hasLength(2));
    expect(
      data.indicators.first.seriesFor('r1').last.month,
      DateTime(2026, 10),
    );
    expect(data.indicators.first.seriesFor('r2'), hasLength(1));
  });

  test('a region reads as the mean of its stations', () {
    final raw = _rawData();
    final stations = raw['stations'] as List<dynamic>;
    stations.add({
      'id': 'st-03',
      'name': 'Stasiun Tiga',
      'regionId': 'r1',
      'lastUpdated': '2026-11-12T10:00:00',
    });
    final sst =
        (raw['indicators'] as List<dynamic>).first as Map<String, dynamic>;
    sst['seriesByStation'] = {
      'st-01': [27.8, 27.9, 28.0],
      'st-02': [26.5, 26.6, 26.7],
      // Second station in r1: the pair must average, not overwrite.
      'st-03': [28.2, 28.1, 28.0],
    };

    final data = parseMonitoringData(raw);
    final series = data.indicators.first.seriesFor('r1');

    expect(series.map((point) => point.value), [28.0, 28.0, 28.0]);
    // r2 keeps its own station, untouched by the neighbour's average.
    expect(
      data.indicators.first.seriesFor('r2').last.value,
      closeTo(26.7, 1e-9),
    );
  });

  test('a silent station does not drag a month down', () {
    final raw = _rawData();
    final stations = raw['stations'] as List<dynamic>;
    stations.add({
      'id': 'st-03',
      'name': 'Stasiun Tiga',
      'regionId': 'r1',
      'lastUpdated': '2026-11-12T10:00:00',
    });
    final sst =
        (raw['indicators'] as List<dynamic>).first as Map<String, dynamic>;
    sst['seriesByStation'] = {
      'st-01': [27.8, 27.9, 28.0],
      'st-02': [26.5, 26.6, 26.7],
      // Reported one month only, so the months after it average st-01 alone
      // instead of counting a missing reading as zero.
      'st-03': [28.4],
    };

    final data = parseMonitoringData(raw);
    final series = data.indicators.first.seriesFor('r1');

    expect(series, hasLength(3));
    expect(series[0].value, closeTo((27.8 + 28.4) / 2, 1e-9));
    expect(series[1].value, closeTo(27.9, 1e-9));
    expect(series[2].value, closeTo(28.0, 1e-9));
  });
  test('parseMonitoringData rejects unknown statuses and types', () {
    final badStatus = _rawData();
    final statusIndicator =
        (badStatus['indicators'] as List<dynamic>).first
            as Map<String, dynamic>;
    statusIndicator['statusByRegion'] = {'r1': 'ditolak', 'r2': 'baik'};
    expect(
      () => parseMonitoringData(badStatus),
      throwsA(isA<FormatException>()),
    );

    final badType = _rawData();
    final typeIndicator =
        (badType['indicators'] as List<dynamic>).first as Map<String, dynamic>;
    typeIndicator['type'] = 'pie';
    expect(() => parseMonitoringData(badType), throwsA(isA<FormatException>()));

    expect(
      () => parseMonitoringData({'regions': const []}),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'the bundled monitoring asset covers four regions and 24 months',
    () async {
      final raw = await rootBundle.loadString('assets/mock/monitoring.json');
      final data = parseMonitoringData(jsonDecode(raw));

      expect(data.regions, hasLength(4));
      expect(data.stations, hasLength(8));
      expect(data.indicators, hasLength(5));
      expect(
        data.indicators.map((i) => i.type),
        containsAll([
          MonitoringIndicatorType.line,
          MonitoringIndicatorType.bar,
        ]),
      );

      for (final station in data.stations) {
        expect(
          data.regions.any((r) => r.id == station.regionId),
          isTrue,
          reason: '${station.id} points at an unknown region',
        );
      }

      for (final indicator in data.indicators) {
        expect(indicator.nameKey, startsWith('monitoring_indicator_'));
        expect(indicator.statusByRegion.keys, hasLength(4));
        for (final region in data.regions) {
          expect(
            indicator.seriesFor(region.id),
            hasLength(24),
            reason: '${indicator.id} needs 24 months for ${region.id}',
          );
          expect(indicator.statusFor(region.id), isNotNull);
        }
      }
    },
  );

  test('the asset region series is the mean of its stations', () async {
    final raw = await rootBundle.loadString('assets/mock/monitoring.json');
    final data = parseMonitoringData(jsonDecode(raw));
    final asset = jsonDecode(raw) as Map<String, dynamic>;
    final stationIds = {
      for (final item in asset['stations'] as List<dynamic>)
        (item as Map<String, dynamic>)['id'] as String:
            item['regionId'] as String,
    };

    for (final item in asset['indicators'] as List<dynamic>) {
      final indicator = item as Map<String, dynamic>;
      final perStation = indicator['seriesByStation'] as Map<String, dynamic>;
      final id = indicator['id'] as String;
      final parsed = data.indicatorById(id)!;

      for (final region in data.regions) {
        final ids = stationIds.entries
            .where((entry) => entry.value == region.id)
            .map((entry) => entry.key)
            .toList();
        expect(ids, isNotEmpty, reason: '$id/${region.id} has no stations');

        final series = parsed.seriesFor(region.id);
        expect(series, hasLength(24), reason: '$id/${region.id} window');
        for (var month = 0; month < 24; month++) {
          final values = [
            for (final station in ids)
              (perStation[station] as List<dynamic>)[month] as num,
          ];
          final mean =
              values.fold<double>(0, (sum, value) => sum + value) /
              values.length;
          expect(
            series[month].value,
            closeTo(mean, 1e-9),
            reason: '$id/${region.id} m$month',
          );
        }
      }
    }
  });
  test('MockMonitoringRepository can simulate a load failure', () async {
    expect(
      () => const MockMonitoringRepository(
        delay: Duration.zero,
        simulateFailure: true,
      ).getMonitoringData(),
      throwsStateError,
    );
  });
}
