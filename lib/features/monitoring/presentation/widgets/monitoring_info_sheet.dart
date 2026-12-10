import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/monitoring.dart';

/// Opens the information sheet at 90% of the screen height.
///
/// P01 step 3 keeps this discoverable detail in a modal bottom sheet instead of
/// a new route, so the filter and scroll position on the page survive.
Future<void> showMonitoringInfoSheet(
  BuildContext context, {
  required MonitoringData data,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.9,
        child: MonitoringInfoSheet(data: data),
      );
    },
  );
}

/// What the numbers mean, how the data is collected, the stations behind it,
/// and one glossary line per indicator.
class MonitoringInfoSheet extends StatelessWidget {
  const MonitoringInfoSheet({super.key, required this.data});

  final MonitoringData data;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            0,
            AppDimens.padding,
            8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('monitoring_sheet_title'),
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('monitoring.sheet.close'),
                tooltip: context.tr('monitoring_sheet_close'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.padding,
              0,
              AppDimens.padding,
              AppDimens.padding,
            ),
            children: [
              // What a number on the page means, since the card above can only
              // show a label and a value.
              _SectionHeader(
                icon: Icons.insights_outlined,
                title: context.tr('monitoring_sheet_reading'),
              ),
              const SizedBox(height: 8),
              _ReadingRow(
                key: const ValueKey('monitoring.sheet.readingValue'),
                icon: Icons.tag_rounded,
                body: context.tr('monitoring_sheet_readingBody'),
              ),
              _ReadingRow(
                key: const ValueKey('monitoring.sheet.readingStatus'),
                icon: Icons.verified_outlined,
                body: context.tr('monitoring_sheet_readingStatus'),
              ),
              _ReadingRow(
                key: const ValueKey('monitoring.sheet.readingTrend'),
                icon: Icons.show_chart_rounded,
                body: context.tr('monitoring_sheet_readingTrend'),
              ),
              const SizedBox(height: AppDimens.padding),
              _SectionHeader(
                icon: Icons.science_outlined,
                title: context.tr('monitoring_sheet_method'),
              ),
              const SizedBox(height: 8),
              Text(
                key: const ValueKey('monitoring.sheet.methodBody'),
                context.tr('monitoring_sheet_methodBody'),
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimens.padding),
              _SectionHeader(
                icon: Icons.sensors_rounded,
                title: context.tr('monitoring_sheet_stations'),
              ),
              const SizedBox(height: 4),
              Text(
                key: const ValueKey('monitoring.sheet.stationSummary'),
                context.tr('monitoring_sheet_stationSummary', {
                  'count': '${data.stations.length}',
                }),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              for (final station in data.stations)
                _StationRow(
                  station: station,
                  regionName:
                      data.regionById(station.regionId)?.name ??
                      station.regionId,
                  lang: lang,
                ),
              const SizedBox(height: AppDimens.padding),
              _SectionHeader(
                icon: Icons.menu_book_outlined,
                title: context.tr('monitoring_sheet_terms'),
              ),
              const SizedBox(height: 8),
              // A glossary line per indicator: the definition alone, because
              // the cards above already print every indicator name.
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.ph'),
                icon: Icons.science_outlined,
                text: context.tr('monitoring_term_ph'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.bleaching'),
                icon: Icons.wb_sunny_outlined,
                text: context.tr('monitoring_term_bleaching'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.coral'),
                icon: Icons.eco_outlined,
                text: context.tr('monitoring_term_coralCover'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.waste'),
                icon: Icons.delete_outline,
                text: context.tr('monitoring_term_wasteDensity'),
              ),
              const SizedBox(height: AppDimens.gap),
              Container(
                padding: const EdgeInsets.all(AppDimens.gap),
                decoration: BoxDecoration(
                  color: AppColors.ocean.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.oceanDeep,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('monitoring_sheet_sample'),
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: AppColors.oceanDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.ocean),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.station,
    required this.regionName,
    required this.lang,
  });

  final Station station;
  final String regionName;
  final String lang;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.place_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  station.name,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('monitoring_sheet_stationMeta', {
                    'region': regionName,
                    'date': Formatters.date(station.lastUpdated, lang),
                  }),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One glossary line: the definition only.
class _TermRow extends StatelessWidget {
  const _TermRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: AppColors.oceanDeep),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One sentence answering “what is this number?”.
class _ReadingRow extends StatelessWidget {
  const _ReadingRow({super.key, required this.icon, required this.body});

  final IconData icon;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: AppColors.ocean),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
