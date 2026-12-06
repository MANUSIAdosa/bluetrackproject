import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/features/monitoring/domain/monitoring.dart';
import 'package:blue_track/features/monitoring/presentation/monitoring_format.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppLocalizations id;
  late AppLocalizations en;

  setUpAll(() async {
    id = await AppLocalizations.delegate.load(const Locale('id'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('number and valueWithUnit follow the active locale', () {
    expect(MonitoringFormat.number(1234.5, decimals: 1, lang: 'id'), '1.234,5');
    expect(MonitoringFormat.number(1234.5, decimals: 1, lang: 'en'), '1,234.5');

    expect(
      MonitoringFormat.valueWithUnit(
        29.42,
        decimals: 1,
        unit: '°C',
        lang: 'id',
      ),
      '29,4 °C',
    );
    expect(
      MonitoringFormat.valueWithUnit(
        29.42,
        decimals: 1,
        unit: '°C',
        lang: 'en',
      ),
      '29.4 °C',
    );
    expect(
      MonitoringFormat.valueWithUnit(45, decimals: 0, unit: '%', lang: 'id'),
      '45%',
    );
    expect(
      MonitoringFormat.valueWithUnit(8.05, decimals: 2, unit: '', lang: 'id'),
      '8,05',
    );
  });

  test('month labels are localized', () {
    final month = DateTime(2026, 5);

    expect(MonitoringFormat.monthShort(month, 'id'), 'Mei');
    expect(MonitoringFormat.monthShort(month, 'en'), 'May');
    expect(MonitoringFormat.monthYear(month, 'id'), 'Mei 2026');
    expect(MonitoringFormat.monthYear(month, 'en'), 'May 2026');
  });

  test('status and trend labels are localized', () {
    expect(MonitoringFormat.statusLabel(id, MonitoringStatus.baik), 'Baik');
    expect(
      MonitoringFormat.statusLabel(id, MonitoringStatus.waspada),
      'Waspada',
    );
    expect(MonitoringFormat.statusLabel(id, MonitoringStatus.kritis), 'Kritis');
    expect(
      MonitoringFormat.statusLabel(en, MonitoringStatus.kritis),
      'Critical',
    );

    const up = MonitoringTrend(
      direction: MonitoringTrendDirection.up,
      delta: 0.4,
    );
    const down = MonitoringTrend(
      direction: MonitoringTrendDirection.down,
      delta: 0.05,
    );
    const flat = MonitoringTrend(
      direction: MonitoringTrendDirection.flat,
      delta: 0,
    );

    expect(
      MonitoringFormat.trendLabel(id, up, valueWithUnit: '0,4 °C', months: 6),
      'naik 0,4 °C dalam 6 bulan terakhir',
    );
    expect(
      MonitoringFormat.trendLabel(id, down, valueWithUnit: '0,05', months: 6),
      'turun 0,05 dalam 6 bulan terakhir',
    );
    expect(
      MonitoringFormat.trendLabel(id, flat, valueWithUnit: '', months: 6),
      'datar dalam 6 bulan terakhir',
    );
    expect(
      MonitoringFormat.trendLabel(en, up, valueWithUnit: '0.4 °C', months: 6),
      'up 0.4 °C over the last 6 months',
    );
  });

  test('summary sentences fill every placeholder', () {
    const up = MonitoringTrend(
      direction: MonitoringTrendDirection.up,
      delta: 0.4,
    );
    const down = MonitoringTrend(
      direction: MonitoringTrendDirection.down,
      delta: 0.05,
    );
    const flat = MonitoringTrend(
      direction: MonitoringTrendDirection.flat,
      delta: 0,
    );

    String summary(AppLocalizations l10n, MonitoringTrend? trend) =>
        MonitoringFormat.summary(
          l10n,
          indicatorName: 'Suhu permukaan laut',
          trend: trend,
          valueWithUnit: '0,4 °C',
          months: 6,
          regionName: 'Wilayah A',
        );

    expect(
      summary(id, up),
      'Suhu permukaan laut naik 0,4 °C dalam 6 bulan terakhir di Wilayah A.',
    );
    expect(
      summary(id, down),
      'Suhu permukaan laut turun 0,4 °C dalam 6 bulan terakhir di Wilayah A.',
    );
    expect(
      summary(id, flat),
      'Suhu permukaan laut relatif datar dalam 6 bulan terakhir di Wilayah A.',
    );
    expect(
      summary(id, null),
      'Suhu permukaan laut belum punya cukup data untuk dibandingkan di Wilayah A.',
    );

    final english = MonitoringFormat.summary(
      en,
      indicatorName: 'Sea surface temperature',
      trend: up,
      valueWithUnit: '0.4 °C',
      months: 6,
      regionName: 'Region A',
    );
    expect(
      english,
      'Sea surface temperature is up 0.4 °C over the last 6 months in Region A.',
    );
    for (final copy in [summary(id, up), summary(id, null), english]) {
      expect(copy.contains('{'), isFalse, reason: 'placeholder left: $copy');
    }
  });

  test('chart semantics speak the same window as the summary', () {
    expect(
      MonitoringFormat.chartSemantics(
        id,
        indicatorName: 'pH air laut',
        regionName: 'Wilayah A',
        months: 6,
      ),
      'Grafik tren pH air laut di Wilayah A, 6 bulan terakhir. Data contoh.',
    );
    expect(
      MonitoringFormat.chartSemantics(
        en,
        indicatorName: 'Sea water pH',
        regionName: 'Region A',
        months: 12,
      ),
      'Trend chart for Sea water pH in Region A, last 12 months. Sample data.',
    );
  });
}
