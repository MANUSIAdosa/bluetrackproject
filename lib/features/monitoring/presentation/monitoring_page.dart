import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/skeleton.dart';
import '../data/monitoring_repository.dart';
import '../domain/monitoring.dart';
import 'widgets/monitoring_filter_bar.dart';
import 'widgets/monitoring_indicator_card.dart';
import 'widgets/monitoring_info_sheet.dart';
import 'widgets/monitoring_trend_chart.dart';

/// P01 “Pemantauan Laut” — a compact filter bar, five selectable indicator
/// rows, and the selected trend chart in the same reading path.
///
/// The page owns the whole selection state (region, period, selected indicator)
/// and recomputes the window locally, so changing a filter or row updates the
/// chart immediately without refetching or leaving the screen. The chart sits
/// directly below the list instead of after a two-column grid, so its title and
/// first plot enter the initial 390×844 viewport and the full chart is one short
/// scroll away. The filter is fixed at normal text sizes and scrolls above
/// 140%, where it would otherwise cover most of the screen.
///
/// The page is a root-level detail screen: it has an app-bar back button and no
/// bottom navigation. It is opened from the Explore app-bar quick access and
/// from the Dampakku sea-data entry; closing it returns to that origin.
class MonitoringPage extends StatefulWidget {
  const MonitoringPage({
    super.key,
    this.repository,
    this.showTrendChart = true,
    this.showInfoAction = true,
  });

  /// Test seam — the router keeps constructing `const MonitoringPage()`.
  final MonitoringRepository? repository;

  /// Capture seams for the staged report. Production keeps both enabled.
  final bool showTrendChart;
  final bool showInfoAction;

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

enum _MonitoringStatus { loading, ready, empty, error }

class _MonitoringPageState extends State<MonitoringPage> {
  MonitoringRepository get _repository =>
      widget.repository ?? const MockMonitoringRepository();

  MonitoringData? _data;
  _MonitoringStatus _status = _MonitoringStatus.loading;
  String? _regionId;
  String? _indicatorId;
  MonitoringRange _range = MonitoringRange.defaultRange;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _status = _MonitoringStatus.loading;
      _data = null;
    });

    try {
      final data = await _repository.getMonitoringData();
      if (!mounted || requestId != _requestId) return;

      if (data.regions.isEmpty || data.indicators.isEmpty) {
        setState(() {
          _data = data;
          _status = _MonitoringStatus.empty;
        });
        return;
      }

      setState(() {
        _data = data;
        _regionId =
            data.regionById(_regionId ?? '')?.id ?? data.regions.first.id;
        _indicatorId =
            data.indicatorById(_indicatorId ?? '')?.id ??
            data.indicators.first.id;
        _status = _MonitoringStatus.ready;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _data = null;
        _status = _MonitoringStatus.error;
      });
    }
  }

  void _onRegionSelected(String regionId) {
    if (regionId == _regionId) return;
    setState(() => _regionId = regionId);
  }

  void _onRangeSelected(MonitoringRange range) {
    if (range == _range) return;
    setState(() => _range = range);
  }

  void _onIndicatorSelected(String indicatorId) {
    if (indicatorId == _indicatorId) return;
    setState(() => _indicatorId = indicatorId);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final data = _data;
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.4;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: largeText ? 92 : null,
        title: Text(
          context.tr('monitoring_title'),
          maxLines: largeText ? 2 : 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.showInfoAction)
            IconButton(
              key: const ValueKey('monitoring.openInfo'),
              tooltip: context.tr('monitoring_openInfo'),
              onPressed: data == null || _status != _MonitoringStatus.ready
                  ? null
                  : () => showMonitoringInfoSheet(
                      context,
                      data: data,
                      regionId: _regionId ?? data.regions.first.id,
                    ),
              icon: const Icon(Icons.info_outline_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(
            detail: data == null
                ? null
                : context.tr('monitoring_offlineLastUpdated', {
                    'date': Formatters.date(data.updatedAt, lang),
                  }),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_status) {
      case _MonitoringStatus.loading:
        return const _MonitoringLoadingView();
      case _MonitoringStatus.error:
        return Padding(
          padding: const EdgeInsets.all(AppDimens.padding),
          child: ErrorState(
            key: const ValueKey('monitoring-error'),
            message: context.tr('monitoring_error'),
            onRetry: _load,
          ),
        );
      case _MonitoringStatus.empty:
        return Padding(
          padding: const EdgeInsets.all(AppDimens.padding),
          child: EmptyState(
            key: const ValueKey('monitoring-empty'),
            icon: Icons.waves_outlined,
            message: context.tr('monitoring_empty'),
          ),
        );
      case _MonitoringStatus.ready:
        return _buildContent(context, _data!);
    }
  }

  Widget _buildContent(BuildContext context, MonitoringData data) {
    final region = data.regionById(_regionId ?? '') ?? data.regions.first;
    final indicator =
        data.indicatorById(_indicatorId ?? '') ?? data.indicators.first;

    final filterBar = MonitoringFilterBar(
      regions: data.regions,
      regionId: region.id,
      range: _range,
      updatedAt: data.updatedAt,
      onRegionChanged: _onRegionSelected,
      onRangeChanged: _onRangeSelected,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _IndicatorHeader(),
        const SizedBox(height: AppDimens.spacingSM),
        _IndicatorList(
          indicators: data.indicators,
          region: region,
          range: _range,
          selectedId: indicator.id,
          onSelected: _onIndicatorSelected,
        ),
        if (widget.showTrendChart) ...[
          const SizedBox(height: AppDimens.padding),
          MonitoringTrendChart(
            indicator: indicator,
            region: region,
            range: _range,
          ),
        ],
      ],
    );
    const contentPadding = EdgeInsets.fromLTRB(
      AppDimens.padding,
      AppDimens.spacingMD,
      AppDimens.padding,
      AppDimens.spacingXL,
    );

    // At 200% text the filter is over a third of the screen. Let it scroll with
    // the content there instead of permanently covering the rows and chart; at
    // normal sizes it stays fixed so the period can change while reading.
    if (MediaQuery.textScalerOf(context).scale(1) >= 1.4) {
      return ListView(
        key: const ValueKey('monitoring-ready'),
        padding: EdgeInsets.zero,
        children: [
          filterBar,
          Padding(padding: contentPadding, child: content),
        ],
      );
    }

    return Column(
      children: [
        filterBar,
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('monitoring-ready'),
            padding: contentPadding,
            child: content,
          ),
        ),
      ],
    );
  }
}

class _IndicatorHeader extends StatelessWidget {
  const _IndicatorHeader();

  @override
  Widget build(BuildContext context) {
    final title = Text(
      context.tr('monitoring_indicatorsTitle'),
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );
    final hint = Text(
      context.tr('monitoring_indicatorsSubtitle'),
      textAlign: TextAlign.end,
      style: const TextStyle(
        fontSize: 11,
        height: 1.4,
        color: AppColors.textSecondary,
      ),
    );

    if (MediaQuery.textScalerOf(context).scale(1) >= 1.4) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 2), hint],
      );
    }
    return Row(
      children: [
        title,
        const SizedBox(width: AppDimens.spacingSM),
        Expanded(child: hint),
      ],
    );
  }
}

/// The five indicators in one card, separated by inset dividers.
///
/// A list keeps long Indonesian names legible, removes the orphan fifth tile,
/// and gives the trend chart a fixed close neighbour: one tap changes a row and
/// the chart directly below animates in the same viewport. Individual rows do
/// not carry their own card borders, so the surface hierarchy stays flat.
class _IndicatorList extends StatelessWidget {
  const _IndicatorList({
    required this.indicators,
    required this.region,
    required this.range,
    required this.selectedId,
    required this.onSelected,
  });

  final List<MonitoringIndicator> indicators;
  final Region region;
  final MonitoringRange range;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < indicators.length; i++) ...[
            MonitoringIndicatorCard(
              key: ValueKey('monitoring.indicator.${indicators[i].id}'),
              indicator: indicators[i],
              region: region,
              range: range,
              selected: indicators[i].id == selectedId,
              onTap: () => onSelected(indicators[i].id),
            ),
            if (i < indicators.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 60,
                color: AppColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

/// Placeholders in the final fixed-bar + list + chart rhythm.
class _MonitoringLoadingView extends StatelessWidget {
  const _MonitoringLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('monitoring-loading'),
      padding: const EdgeInsets.fromLTRB(
        AppDimens.padding,
        10,
        AppDimens.padding,
        AppDimens.spacingXL,
      ),
      children: [
        const Row(
          children: [
            Skeleton(width: 54, height: 14),
            SizedBox(width: AppDimens.spacingSM),
            Expanded(child: Skeleton(height: 48, radius: 12)),
          ],
        ),
        const SizedBox(height: AppDimens.spacingSM),
        const Row(
          children: [
            Skeleton(width: 54, height: 14),
            SizedBox(width: AppDimens.spacingSM),
            Expanded(child: Skeleton(height: 40, radius: 20)),
          ],
        ),
        const SizedBox(height: AppDimens.spacingMD),
        const Row(
          children: [
            Skeleton(width: 150, height: 14),
            Spacer(),
            Skeleton(width: 76, height: 22, radius: 8),
          ],
        ),
        const SizedBox(height: AppDimens.spacingMD),
        const Row(
          children: [
            Skeleton(width: 90, height: 16),
            Spacer(),
            Skeleton(width: 140, height: 12),
          ],
        ),
        const SizedBox(height: AppDimens.spacingSM),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var row = 0; row < 5; row++) ...[
                const _SkeletonRow(),
                if (row < 4)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 60,
                    color: AppColors.border,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDimens.padding),
        const Skeleton(height: 300, radius: 16),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Skeleton(width: 36, height: 36, radius: 18),
          SizedBox(width: AppDimens.spacingMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 120, height: 13),
                SizedBox(height: 6),
                Skeleton(width: 76, height: 10),
              ],
            ),
          ),
          SizedBox(width: AppDimens.spacingSM),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Skeleton(width: 72, height: 20),
              SizedBox(height: 6),
              Skeleton(width: 60, height: 18, radius: 9),
            ],
          ),
        ],
      ),
    );
  }
}
