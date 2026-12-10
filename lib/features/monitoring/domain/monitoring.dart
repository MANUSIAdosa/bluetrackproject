import 'package:flutter/foundation.dart';

/// P01 “Pemantauan Laut” domain models.
///
/// The mock asset carries monthly readings per region for each indicator; the
/// page, cards, and chart only read these models, so a real monitoring API can
/// replace [MockMonitoringRepository] later without touching the widgets.

/// Health of one indicator in one region. Always shown with an icon + text so
/// the condition never depends on colour alone.
enum MonitoringStatus { baik, waspada, kritis }

/// How an indicator is drawn in the trend section: a line for continuous
/// readings, bars for density-style counts.
enum MonitoringIndicatorType { line, bar }

/// Direction of a computed trend. [flat] means the change rounds to zero at
/// the indicator's own precision.
enum MonitoringTrendDirection { up, down, flat }

/// Window options of the period filter.
enum MonitoringRange {
  threeMonths(3, 'monitoring_range_3m'),
  sixMonths(6, 'monitoring_range_6m'),
  twelveMonths(12, 'monitoring_range_12m');

  const MonitoringRange(this.months, this.labelKey);

  /// Number of monthly points in the selected window.
  final int months;

  /// Localization key of the segmented-button label.
  final String labelKey;

  /// Default window: “6 bln”.
  static const defaultRange = MonitoringRange.sixMonths;

  /// Resolves a persisted or queried id (e.g. “6_months”).
  static MonitoringRange? fromId(String? id) {
    for (final range in values) {
      if (range.name == id || range.months.toString() == id) return range;
    }
    return null;
  }
}

/// One of the four fictional monitoring regions.
@immutable
class Region {
  const Region({required this.id, required this.name});

  final String id;

  /// Display name from the mock asset (e.g. “Wilayah A”).
  final String name;
}

/// One monitoring station. [lastUpdated] is the last time its readings were
/// sent, so the information sheet can show it per station.
@immutable
class Station {
  const Station({
    required this.id,
    required this.name,
    required this.regionId,
    required this.lastUpdated,
  });

  final String id;
  final String name;
  final String regionId;
  final DateTime lastUpdated;
}

/// A single monthly reading.
@immutable
class MonitoringPoint {
  const MonitoringPoint({required this.month, required this.value});

  /// First day of the month, oldest first in a series.
  final DateTime month;

  final double value;
}

/// One of the five monitoring indicators.
///
/// The mock asset stores 24 monthly readings per region, not per station, so a
/// region's series is what its stations measured together. If the API later
/// reports per station, the repository has to aggregate before the UI so the
/// sheet's "average of the region's stations" copy stays true.
@immutable
class MonitoringIndicator {
  const MonitoringIndicator({
    required this.id,
    required this.nameKey,
    required this.unit,
    required this.type,
    required this.decimals,
    required this.seriesByRegion,
    required this.statusByRegion,
  });

  final String id;

  /// Localization key, never a hardcoded label (e.g.
  /// “monitoring_indicator_sst”).
  final String nameKey;

  /// Unit shown next to the value; empty for unitless indicators (pH).
  final String unit;

  final MonitoringIndicatorType type;

  /// Decimal places used by the value, trend, and summary copy.
  final int decimals;

  /// Monthly readings per region id, oldest month first. Already the region's
  /// own series: nothing in the UI averages stations together.
  final Map<String, List<MonitoringPoint>> seriesByRegion;

  /// Status per region id.
  final Map<String, MonitoringStatus> statusByRegion;

  List<MonitoringPoint> seriesFor(String regionId) =>
      seriesByRegion[regionId] ?? const [];

  MonitoringStatus? statusFor(String regionId) => statusByRegion[regionId];
}

/// Everything the page needs in one load: regions, stations, and indicators.
@immutable
class MonitoringData {
  const MonitoringData({
    required this.regions,
    required this.stations,
    required this.indicators,
    required this.updatedAt,
  });

  final List<Region> regions;
  final List<Station> stations;
  final List<MonitoringIndicator> indicators;

  /// Last time the mock dataset was refreshed; the offline banner shows it.
  final DateTime updatedAt;

  Region? regionById(String id) {
    for (final region in regions) {
      if (region.id == id) return region;
    }
    return null;
  }

  MonitoringIndicator? indicatorById(String id) {
    for (final indicator in indicators) {
      if (indicator.id == id) return indicator;
    }
    return null;
  }

  List<Station> stationsInRegion(String regionId) => [
    for (final station in stations)
      if (station.regionId == regionId) station,
  ];
}

/// A computed trend: [delta] is the absolute change and [direction] keeps the
/// sign readable. formatting happens in the presentation layer.
@immutable
class MonitoringTrend {
  const MonitoringTrend({required this.direction, required this.delta});

  final MonitoringTrendDirection direction;
  final double delta;

  /// Signed change, convenient for tests and colour decisions.
  double get signedDelta =>
      direction == MonitoringTrendDirection.down ? -delta : delta;

  bool get isFlat => direction == MonitoringTrendDirection.flat;
}
