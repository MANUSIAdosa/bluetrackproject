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
import 'widgets/monitoring_filter_card.dart';
import 'widgets/monitoring_indicator_card.dart';
import 'widgets/monitoring_info_sheet.dart';
import 'widgets/monitoring_trend_chart.dart';

/// P01 “Pemantauan Laut” — one scrollable screen with a filter, five indicator
/// cards, a trend chart, and an information sheet.
///
/// The page owns the whole selection state (region, period, selected card) and
/// recomputes the window locally, so changing a filter or card updates the
/// chart immediately without refetching or leaving the screen. The
/// information sheet is a modal bottom sheet, not a new route, which keeps the
/// filter and scroll position intact when it closes.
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

  void _reset() {
    final data = _data;

    setState(() {
      _range = MonitoringRange.defaultRange;
      if (data != null && data.regions.isNotEmpty) {
        _regionId = data.regions.first.id;
      }
      if (data != null && data.indicators.isNotEmpty) {
        _indicatorId = data.indicators.first.id;
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.tr('monitoring_resetDone'))),
      );
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final data = _data;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('monitoring_title'))),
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
            actionLabel: context.tr('monitoring_reset'),
            onAction: _reset,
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

    return SingleChildScrollView(
      key: const ValueKey('monitoring-ready'),
      padding: const EdgeInsets.symmetric(vertical: AppDimens.padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
            child: MonitoringFilterCard(
              regions: data.regions,
              regionId: region.id,
              range: _range,
              onRegionChanged: _onRegionSelected,
              onRangeChanged: _onRangeSelected,
              onReset: _reset,
            ),
          ),
          const SizedBox(height: AppDimens.padding),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
            child: _IndicatorHeader(
              onOpenInfo: widget.showInfoAction
                  ? () => showMonitoringInfoSheet(context, data: data)
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
            child: _IndicatorGrid(
              indicators: data.indicators,
              region: region,
              range: _range,
              selectedId: indicator.id,
              onSelected: _onIndicatorSelected,
            ),
          ),
          if (widget.showTrendChart) ...[
            const SizedBox(height: AppDimens.padding),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.padding,
              ),
              child: MonitoringTrendChart(
                indicator: indicator,
                region: region,
                range: _range,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IndicatorHeader extends StatelessWidget {
  const _IndicatorHeader({required this.onOpenInfo});

  final VoidCallback? onOpenInfo;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('monitoring_indicatorsTitle'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr('monitoring_indicatorsSubtitle'),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (onOpenInfo != null)
          IconButton(
            key: const ValueKey('monitoring.openInfo'),
            tooltip: context.tr('monitoring_openInfo'),
            onPressed: onOpenInfo,
            icon: const Icon(Icons.info_outline_rounded),
          ),
      ],
    );
  }
}

/// Two fixed columns built from rows, so the cards in one row share a height.
class _IndicatorGrid extends StatelessWidget {
  const _IndicatorGrid({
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
    final rows = <Widget>[];
    for (var i = 0; i < indicators.length; i += 2) {
      final first = indicators[i];
      final second = i + 1 < indicators.length ? indicators[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _card(context, first)),
              const SizedBox(width: AppDimens.gap),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _card(context, second),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < indicators.length) {
        rows.add(const SizedBox(height: AppDimens.gap));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _card(BuildContext context, MonitoringIndicator indicator) {
    return MonitoringIndicatorCard(
      key: ValueKey('monitoring.indicator.${indicator.id}'),
      indicator: indicator,
      region: region,
      range: range,
      selected: indicator.id == selectedId,
      onTap: () => onSelected(indicator.id),
    );
  }
}

/// Card-shaped placeholders so the loading state keeps the final layout.
class _MonitoringLoadingView extends StatelessWidget {
  const _MonitoringLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('monitoring-loading'),
      padding: const EdgeInsets.symmetric(vertical: AppDimens.padding),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Skeleton(width: 120, height: 16),
                  const SizedBox(height: AppDimens.gap),
                  const Skeleton(height: 48, radius: 12),
                  const SizedBox(height: AppDimens.gap),
                  const Skeleton(width: 80, height: 12),
                  const SizedBox(height: 8),
                  const Skeleton(width: 240, height: 32, radius: 16),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Skeleton(width: 120, height: 16),
              const SizedBox(height: 8),
              const Skeleton(width: 200, height: 12),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.gap),
        for (var row = 0; row < 3; row++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
            child: Row(
              children: const [
                Expanded(child: _SkeletonCard()),
                SizedBox(width: AppDimens.gap),
                Expanded(child: _SkeletonCard()),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gap),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Skeleton(height: 220, radius: 16),
        ),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 32, height: 32, radius: 16),
            SizedBox(height: 12),
            Skeleton(width: 100, height: 14),
            SizedBox(height: 8),
            Skeleton(width: 70, height: 22),
          ],
        ),
      ),
    );
  }
}
