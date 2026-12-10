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

/// Three-part information sheet: stations, collection method, and terms.
///
/// Every station is listed, grouped by region, so the reader can see where a
/// number comes from without leaving the sheet.
class MonitoringInfoSheet extends StatelessWidget {
  const MonitoringInfoSheet({super.key, required this.data});

  final MonitoringData data;

  /// Every region in data order with its stations, skipping regions that have
  /// none so no empty heading is printed.
  List<({Region region, List<Station> stations})> get _regionsWithStations => [
    for (final region in data.regions)
      (
        region: region,
        stations: data.stations
            .where((station) => station.regionId == region.id)
            .toList(growable: false),
      ),
  ].where((group) => group.stations.isNotEmpty).toList(growable: false);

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
        // Title is the sheet's only level-0 heading; sections and regions nest
        // under it, so a rule marks where the body starts.
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.padding,
              0,
              AppDimens.padding,
              AppDimens.padding,
            ),
            children: [
              _SectionHeader(
                icon: Icons.science_outlined,
                title: context.tr('monitoring_sheet_method'),
              ),
              const SizedBox(height: 8),
              Text(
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
                context.tr('monitoring_sheet_stationsIntro'),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              for (final group in _regionsWithStations)
                _RegionGroup(
                  key: ValueKey('monitoring.sheet.region.${group.region.id}'),
                  regionName: group.region.name,
                  stations: group.stations,
                  lang: lang,
                  subtitle: context.tr('monitoring_sheet_stationSubtitle'),
                ),
              const SizedBox(height: AppDimens.padding),
              _SectionHeader(
                icon: Icons.menu_book_outlined,
                title: context.tr('monitoring_sheet_terms'),
              ),
              const SizedBox(height: 8),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.ph'),
                icon: Icons.water_drop_outlined,
                title: context.tr('monitoring_indicator_ph'),
                body: context.tr('monitoring_term_ph'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.bleaching'),
                icon: Icons.wb_sunny_outlined,
                title: context.tr('monitoring_indicator_bleaching'),
                body: context.tr('monitoring_term_bleaching'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.coral'),
                icon: Icons.filter_hdr_outlined,
                title: context.tr('monitoring_indicator_coral'),
                body: context.tr('monitoring_term_coralCover'),
              ),
              _TermRow(
                key: const ValueKey('monitoring.sheet.term.waste'),
                icon: Icons.delete_outline,
                title: context.tr('monitoring_indicator_waste'),
                body: context.tr('monitoring_term_wasteDensity'),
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

/// One region's stations under a quiet region heading, so the eight places
/// read as four groups the same way the page groups its numbers.
class _RegionGroup extends StatelessWidget {
  const _RegionGroup({
    super.key,
    required this.regionName,
    required this.stations,
    required this.lang,
    required this.subtitle,
  });

  final String regionName;
  final List<Station> stations;
  final String lang;

  /// Monitor count for the region heading, or an empty string when the data
  /// does not carry it.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 16,
                color: AppColors.oceanDeep,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      // Data has one station per region today; listing more
                      // under a heading needs no copy change.
                      TextSpan(text: regionName),
                      TextSpan(
                        text: subtitle.isEmpty ? '' : '  ·  $subtitle',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: AppColors.oceanDeep,
                  ),
                ),
              ),
            ],
          ),
          for (final station in stations)
            _StationRow(station: station, lang: lang, subtitle: subtitle),
        ],
      ),
    );
  }
}

/// One station line: its name, with the last update reading as a short note
/// underneath. The name gets the full width because a long name next to a
/// date shatters into slivers once the text is scaled up.
class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.station,
    required this.lang,
    required this.subtitle,
  });

  final Station station;
  final String lang;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 22, top: 3),
      // A list child is not width-bounded, so the name would lay out on one
      // endless line instead of wrapping to the group's width.
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              station.name,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              context.tr('monitoring_sheet_stationMeta', {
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
    );
  }
}

class _TermRow extends StatelessWidget {
  const _TermRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimens.gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: AppColors.oceanDeep),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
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
