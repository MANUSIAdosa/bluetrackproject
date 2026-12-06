import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../domain/monitoring.dart';

/// Locale-aware formatting and copy for “Pemantauan Laut”.
///
/// Pure functions only: no BuildContext, so the summary and trend copy can be
/// unit-tested without pumping a widget. The active language still comes from
/// the request, matching the rest of the app (id is the fallback).
abstract final class MonitoringFormat {
  static String _locale(String lang) => lang == 'en' ? 'en_US' : 'id_ID';

  /// Fixed decimal places, e.g. “29,4” in Indonesian or “29.4” in English.
  static String number(
    num value, {
    required int decimals,
    required String lang,
  }) {
    return NumberFormat.decimalPatternDigits(
      locale: _locale(lang),
      decimalDigits: decimals,
    ).format(value);
  }

  /// Value plus its unit: “29,4 °C”, “45%”, or just “8,05” when unitless.
  static String valueWithUnit(
    num value, {
    required int decimals,
    required String unit,
    required String lang,
  }) {
    final formatted = number(value, decimals: decimals, lang: lang);
    if (unit.isEmpty) return formatted;
    // Percent signs hug the number in both languages; other units get a space.
    return unit == '%' ? '$formatted%' : '$formatted $unit';
  }

  /// Three-letter month for the chart's x-axis, e.g. “Mei” / “May”.
  static String monthShort(DateTime month, String lang) {
    Formatters.ensureDateSymbols();
    return DateFormat.MMM(_locale(lang)).format(month);
  }

  /// Full month + year for tooltips and captions, e.g. “Mei 2026”.
  static String monthYear(DateTime month, String lang) {
    Formatters.ensureDateSymbols();
    return DateFormat.yMMM(_locale(lang)).format(month);
  }

  /// Long date for station and dataset refresh times.
  static String date(DateTime date, String lang) => Formatters.date(date, lang);

  /// Status word; always paired with an icon so colour is never the only cue.
  static String statusLabel(AppLocalizations l10n, MonitoringStatus status) =>
      l10n.text('monitoring_status_${status.name}');

  /// Trend sentence under the card value, e.g.
  /// “naik 0,4 °C dalam 6 bulan terakhir”.
  ///
  /// [months] must match the window used to compute [trend] so the copy and the
  /// chart describe the same span.
  static String trendLabel(
    AppLocalizations l10n,
    MonitoringTrend trend, {
    required String valueWithUnit,
    required int months,
  }) {
    return switch (trend.direction) {
      MonitoringTrendDirection.up => l10n.text('monitoring_trend_up', {
        'value': valueWithUnit,
        'months': '$months',
      }),
      MonitoringTrendDirection.down => l10n.text('monitoring_trend_down', {
        'value': valueWithUnit,
        'months': '$months',
      }),
      MonitoringTrendDirection.flat => l10n.text('monitoring_trend_flat', {
        'months': '$months',
      }),
    };
  }

  /// One-sentence summary under the chart, e.g.
  /// “pH turun 0,05 dalam 6 bulan terakhir di Wilayah A.”
  ///
  /// [trend] comes from [monitoringChangeWithinWindow] so the wording “dalam
  /// {n} bulan terakhir” matches what the chart draws.
  static String summary(
    AppLocalizations l10n, {
    required String indicatorName,
    required MonitoringTrend? trend,
    required String valueWithUnit,
    required int months,
    required String regionName,
  }) {
    final args = {
      'indicator': indicatorName,
      'value': valueWithUnit,
      'months': '$months',
      'region': regionName,
    };
    if (trend == null) {
      return l10n.text('monitoring_summary_unavailable', args);
    }
    return switch (trend.direction) {
      MonitoringTrendDirection.up => l10n.text('monitoring_summary_up', args),
      MonitoringTrendDirection.down => l10n.text(
        'monitoring_summary_down',
        args,
      ),
      MonitoringTrendDirection.flat => l10n.text(
        'monitoring_summary_flat',
        args,
      ),
    };
  }

  /// Accessible label for the chart canvas; fl_chart itself exposes no
  /// semantics, so the wrapper speaks the same numbers as the summary.
  static String chartSemantics(
    AppLocalizations l10n, {
    required String indicatorName,
    required String regionName,
    required int months,
  }) {
    return l10n.text('monitoring_chart_semantics', {
      'indicator': indicatorName,
      'region': regionName,
      'months': '$months',
    });
  }
}
