import 'dart:async';

import 'package:blue_track/features/impact/data/impact_repository.dart';
import 'package:blue_track/features/impact/domain/impact_overview.dart';
import 'package:blue_track/features/monitoring/data/monitoring_repository.dart';
import 'package:blue_track/features/monitoring/domain/monitoring.dart';

/// Deterministic P01 fixtures: four regions, five indicators with 24 months,
/// and eight stations. Values rise with the month index so trend assertions
/// are predictable; Wilayah D is flat at every indicator.
const _regionIds = ['wilayah-a', 'wilayah-b', 'wilayah-c', 'wilayah-d'];
const _regionNames = ['Wilayah A', 'Wilayah B', 'Wilayah C', 'Wilayah D'];
const _regionFactors = [0.0, -0.4, 0.5, -0.1];

const _statuses = {
  'wilayah-a': MonitoringStatus.waspada,
  'wilayah-b': MonitoringStatus.baik,
  'wilayah-c': MonitoringStatus.kritis,
  'wilayah-d': MonitoringStatus.baik,
};

const _stationNames = [
  'Stasiun Bahari Utara',
  'Stasiun Bahari Selatan',
  'Stasiun Karang Timur',
  'Stasiun Karang Barat',
  'Stasiun Muara Cemara',
  'Stasiun Muara Bakau',
  'Stasiun Pulau Kecil',
  'Stasiun Teluk Dalam',
];

MonitoringData buildMonitoringData({
  bool withRegions = true,
  bool withIndicators = true,
  DateTime? updatedAt,
}) {
  final regions = withRegions
      ? [
          for (var i = 0; i < _regionIds.length; i++)
            Region(id: _regionIds[i], name: _regionNames[i]),
        ]
      : <Region>[];
  final stations = withRegions
      ? [
          for (var i = 0; i < _stationNames.length; i++)
            Station(
              id: 'st-0${i + 1}',
              name: _stationNames[i],
              // Same pairing as assets/mock/monitoring.json: two stations
              // per region, in order.
              regionId: _regionIds[(i ~/ 2) % _regionIds.length],
              lastUpdated: DateTime(2026, 11, 10 - i),
            ),
        ]
      : <Station>[];
  final indicators = withIndicators
      ? [for (final spec in _specs) _buildIndicator(spec)]
      : <MonitoringIndicator>[];

  return MonitoringData(
    regions: regions,
    stations: stations,
    indicators: indicators,
    updatedAt: updatedAt ?? DateTime(2026, 11, 12),
  );
}

MonitoringIndicator _buildIndicator(_IndicatorSpec spec) {
  final seriesByRegion = <String, List<MonitoringPoint>>{};
  for (var region = 0; region < _regionIds.length; region++) {
    final id = _regionIds[region];
    final flat = id == 'wilayah-d';
    seriesByRegion[id] = [
      for (var i = 0; i < 24; i++)
        MonitoringPoint(
          month: DateTime(2024, 12 + i),
          value: double.parse(
            (spec.base +
                    _regionFactors[region] * spec.offsetScale +
                    (flat ? 0 : spec.step * i))
                .toStringAsFixed(spec.decimals),
          ),
        ),
    ];
  }

  return MonitoringIndicator(
    id: spec.id,
    nameKey: spec.nameKey,
    unit: spec.unit,
    type: spec.type,
    decimals: spec.decimals,
    seriesByRegion: seriesByRegion,
    statusByRegion: Map.of(_statuses),
  );
}

const _specs = [
  _IndicatorSpec(
    id: 'sea_surface_temperature',
    nameKey: 'monitoring_indicator_sst',
    unit: '°C',
    type: MonitoringIndicatorType.line,
    decimals: 1,
    base: 27.8,
    step: 0.045,
    offsetScale: 0.8,
  ),
  _IndicatorSpec(
    id: 'coral_bleaching_risk',
    nameKey: 'monitoring_indicator_bleaching',
    unit: '%',
    type: MonitoringIndicatorType.line,
    decimals: 0,
    base: 9,
    step: 1.35,
    offsetScale: 8,
  ),
  _IndicatorSpec(
    id: 'sea_water_ph',
    nameKey: 'monitoring_indicator_ph',
    unit: '',
    type: MonitoringIndicatorType.line,
    decimals: 2,
    base: 8.1,
    step: -0.006,
    offsetScale: -0.02,
  ),
  _IndicatorSpec(
    id: 'waste_density',
    nameKey: 'monitoring_indicator_waste',
    unit: 'kg/m²',
    type: MonitoringIndicatorType.bar,
    decimals: 2,
    base: 1.2,
    step: 0.035,
    offsetScale: 0.5,
  ),
  _IndicatorSpec(
    id: 'coral_cover',
    nameKey: 'monitoring_indicator_coral',
    unit: '%',
    type: MonitoringIndicatorType.line,
    decimals: 0,
    base: 62,
    step: -0.35,
    offsetScale: -3,
  ),
];

class _IndicatorSpec {
  const _IndicatorSpec({
    required this.id,
    required this.nameKey,
    required this.unit,
    required this.type,
    required this.decimals,
    required this.base,
    required this.step,
    required this.offsetScale,
  });

  final String id;
  final String nameKey;
  final String unit;
  final MonitoringIndicatorType type;
  final int decimals;
  final double base;
  final double step;
  final double offsetScale;
}

/// In-memory P01 repository; mutate [shouldFail] between retries.
class FakeMonitoringRepository implements MonitoringRepository {
  FakeMonitoringRepository({MonitoringData? data, this.delay = Duration.zero})
    : data = data ?? buildMonitoringData();

  MonitoringData data;
  Duration delay;
  bool shouldFail = false;
  int callCount = 0;

  @override
  Future<MonitoringData> getMonitoringData() async {
    callCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (shouldFail) {
      throw StateError('Simulated monitoring-load failure');
    }
    return data;
  }
}

/// A repository whose future stays pending until the test completes it.
class PendingMonitoringRepository implements MonitoringRepository {
  final completer = Completer<MonitoringData>();

  @override
  Future<MonitoringData> getMonitoringData() => completer.future;
}

/// P09 overview fake for the Dampakku entry test. Pass [overview] to force a
/// specific state (for example an empty contribution history).
class FakeImpactRepository implements ImpactRepository {
  FakeImpactRepository({this.customOverview});

  final ImpactOverview? customOverview;

  @override
  Future<ImpactOverview> getOverview() async {
    final override = customOverview;
    if (override != null) return override;

    final months = [
      for (var i = 0; i < 12; i++)
        ImpactContribution(
          month: DateTime(2025, 12 + i),
          reports: 1,
          actions: 1,
          wasteKg: 1.5,
          supportAmount: 10000,
        ),
    ];

    return ImpactOverview(
      summary: const ImpactSummary(
        reports: 12,
        actions: 12,
        wasteKg: 18,
        supportAmount: 120000,
      ),
      goal: ImpactGoal(
        month: months.last.month,
        completed: 2,
        target: 4,
        progress: 0.5,
      ),
      sixMonths: months.sublist(6),
      twelveMonths: months,
      months: months,
    );
  }
}
