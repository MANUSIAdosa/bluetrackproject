import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/contribution_badge.dart';
import '../../../shared/widgets/login_prompt_card.dart';
import '../../../shared/widgets/notification_bell.dart';
import '../../../shared/widgets/progress_ring.dart';
import '../../../shared/widgets/skeleton.dart';
import '../data/impact_repository.dart';
import '../domain/impact_overview.dart';
import '../domain/badge_rules.dart';

/// P09 My Impact — the signed-in user's contribution dashboard.
///
/// The summary totals, monthly goal and both chart windows come from
/// [ImpactRepository]; this page only formats and lays them out. Signed-out
/// users keep the P02 login prompt in place instead of being redirected away
/// from the tab.
class ImpactPage extends StatefulWidget {
  const ImpactPage({super.key, this.repository});

  /// Test seam — the router keeps constructing `const ImpactPage()`.
  final ImpactRepository? repository;

  @override
  State<ImpactPage> createState() => _ImpactPageState();
}

enum _ImpactStatus { loading, ready, empty, error }

class _ImpactPageState extends State<ImpactPage> {
  ImpactOverview? _overview;
  String? _displayName;
  _ImpactStatus _status = _ImpactStatus.loading;
  int _months = 6;
  int _historyCount = 6;
  int _requestId = 0;

  ImpactRepository get _repository =>
      widget.repository ?? const MockImpactRepository();

  @override
  void initState() {
    super.initState();
    AuthController.instance.addListener(_onAuthChanged);
    if (AuthController.instance.signedIn) _load();
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (!AuthController.instance.signedIn) {
      setState(() {
        _overview = null;
        _displayName = null;
        _status = _ImpactStatus.loading;
        _months = 6;
        _historyCount = 6;
        _requestId++;
      });
      return;
    }
    if (_overview == null) _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _status = _ImpactStatus.loading;
      _overview = null;
    });

    try {
      final overview = await _repository.getOverview();

      if (!mounted || requestId != _requestId) return;
      setState(() {
        _overview = overview;
        _status = overview.hasContributions
            ? _ImpactStatus.ready
            : _ImpactStatus.empty;
      });

      // The greeting never gates the contribution content: secure storage can
      // be slow or unavailable (widget tests), so the name loads afterwards
      // and simply falls back to the localized generic greeting on failure.
      String? displayName;
      try {
        displayName = await AuthRepository.instance.readDisplayName();
      } catch (_) {
        // Keep the generic greeting instead of blocking the page.
      }

      if (!mounted || requestId != _requestId || displayName == null) return;
      setState(() => _displayName = displayName);
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _overview = null;
        _status = _ImpactStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageBar(
        title: Text(context.tr('nav.impact')),
        actions: const [NotificationBell(), SizedBox(width: 8)],
      ),
      body: ListenableBuilder(
        listenable: AuthController.instance,
        builder: (context, _) {
          if (!AuthController.instance.signedIn) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: LoginPromptCard(returnLocation: '/impact'),
            );
          }

          if (_status == _ImpactStatus.error) {
            return _buildFeedback(
              context,
              ErrorState(
                message: context.tr('impact.loadError'),
                onRetry: _load,
              ),
            );
          }
          if (_status == _ImpactStatus.empty) {
            // New supporters see the same Data laut entry as contributors, so
            // Pemantauan Laut stays reachable before the first donation.
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: AppDimens.padding),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.padding,
                  ),
                  child: _ImpactGreeting(
                    name: _displayName ?? context.tr('impact.greetingFallback'),
                  ),
                ),
                const SizedBox(height: AppDimens.padding),
                EmptyState(
                  icon: Icons.waves_outlined,
                  message: context.tr('impact.empty.message'),
                  actionLabel: context.tr('report_title'),
                  onAction: () => context.push(Routes.report),
                ),
                const SizedBox(height: AppDimens.padding),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.padding,
                  ),
                  child: _SeaDataSection(
                    onOpen: () => context.push(Routes.monitoring),
                  ),
                ),
              ],
            );
          }

          final overview = _overview;
          if (_status == _ImpactStatus.loading || overview == null) {
            return const _ImpactLoadingView();
          }
          return _buildContent(context, overview);
        },
      ),
    );
  }

  Widget _buildFeedback(BuildContext context, Widget state) {
    final name = _displayName ?? context.tr('impact.greetingFallback');
    return Padding(
      padding: const EdgeInsets.all(AppDimens.padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ImpactGreeting(name: name),
          const SizedBox(height: AppDimens.padding),
          Expanded(child: state),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, ImpactOverview overview) {
    final lang = Localizations.localeOf(context).languageCode;
    final name = _displayName ?? context.tr('impact.greetingFallback');

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.padding),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _ImpactGreeting(name: name),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _ImpactGoalCard(goal: overview.goal),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _ContributionBadges(summary: overview.summary),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppDimens.gap,
              crossAxisSpacing: AppDimens.gap,
               mainAxisExtent: 166,
            ),
            children: [
              _ImpactStatCard(
                key: const ValueKey('impact-stat-reports'),
                icon: Icons.assignment_turned_in_outlined,
                color: AppColors.ocean,
                value: Formatters.number(overview.summary.reports, lang),
                label: context.tr('impact.stat.reports'),
                description: context.tr('impact.stat.reports.description'),
              ),
              _ImpactStatCard(
                key: const ValueKey('impact-stat-actions'),
                icon: Icons.groups_2_outlined,
                color: AppColors.teal,
                value: Formatters.number(overview.summary.actions, lang),
                label: context.tr('impact.stat.actions'),
                description: context.tr('impact.stat.actions.description'),
              ),
              _ImpactStatCard(
                key: const ValueKey('impact-stat-waste'),
                icon: Icons.recycling_outlined,
                color: AppColors.coral,
                value:
                    '${Formatters.number(overview.summary.wasteKg, lang)} '
                    '${context.tr('impact.unit.kg')}',
                label: context.tr('impact.stat.waste'),
                description: context.tr('impact.stat.waste.description'),
              ),
              _ImpactStatCard(
                key: const ValueKey('impact-stat-support'),
                icon: Icons.volunteer_activism_outlined,
                color: AppColors.oceanDeep,
                value: Formatters.currency(
                  overview.summary.supportAmount,
                  lang,
                ),
                label: context.tr('impact.stat.support'),
                description: context.tr('impact.stat.support.description'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('impact.range.lastMonths', {'months': '$_months'}),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              Slider(
                min: 3,
                max: 12,
                divisions: 9,
                value: _months.toDouble(),
                label: '$_months',
                onChanged: (value) => setState(() => _months = value.round()),
              ),
              _MonthlyImpactChart(
                points: overview.chartFor(_months),
                months: _months,
                maxY: overview.months.fold<int>(0, (m, p) => math.max(m, p.activityCount)),
              ),
              const SizedBox(height: AppDimens.padding),
              _ImpactHistory(
                months: overview.months,
                visibleCount: _historyCount,
                onLoadMore: () => setState(() => _historyCount = overview.months.length),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.padding),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SeaDataSection(onOpen: () => context.push(Routes.monitoring)),
        ),
      ],
    );
  }
}

/// “Data laut” — the P01 entry point on Dampakku.
///
/// The card opens `/monitoring` above the shell; it never fetches monitoring
/// data itself, so Dampakku keeps its existing repository and states.
class _SeaDataSection extends StatelessWidget {
  const _SeaDataSection({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final title = context.tr('impact.seaData.cardTitle');
    final meta = context.tr('impact.seaData.cardMeta');
    final open = context.tr('impact.seaData.open');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('impact.seaData.title'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr('impact.seaData.body'),
          style: const TextStyle(
            fontSize: 12,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppDimens.gap),
        Semantics(
          container: true,
          button: true,
          label: '$title. $meta. $open',
          excludeSemantics: true,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('impact-sea-data'),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.ocean.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.monitor_heart_outlined,
                        size: 20,
                        color: AppColors.ocean,
                      ),
                    ),
                    const SizedBox(width: AppDimens.gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meta,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContributionBadges extends StatelessWidget {
  const _ContributionBadges({required this.summary});
  final ImpactSummary summary;

  @override
  Widget build(BuildContext context) {
    final earned = contributionBadgeRules(
      reports: summary.reports,
      actions: summary.actions,
    );
    const icons = [Icons.flag_outlined, Icons.assignment_turned_in_outlined, Icons.groups_2_outlined];
    const keys = ['impact_badge_first_report', 'impact_badge_five_reports', 'impact_badge_action'];
    const requirementKeys = ['impact_badge_first_requirement', 'impact_badge_five_requirement', 'impact_badge_action_requirement'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('impact_badges_title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: AppDimens.spacingSM),
      Row(children: [
        for (var i = 0; i < earned.length; i++)
          Expanded(child: Padding(
            padding: EdgeInsets.only(right: i < earned.length - 1 ? AppDimens.spacingSM : 0),
            child: ContributionBadge(
              name: context.tr(keys[i]), icon: icons[i], unlocked: earned[i].unlocked,
              current: earned[i].current, target: earned[i].target,
              requirement: context.tr(requirementKeys[i]),
              openLabel: context.tr('impact_badge_open'),
              lockedLabel: context.tr('impact_badge_locked'),
            ),
          )),
      ]),
    ]);
  }
}

/// Greeting block shared by the ready, empty and error states.
class _ImpactGreeting extends StatelessWidget {
  const _ImpactGreeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('impact.greeting', {'name': name}),
          style: const TextStyle(
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('impact.subtitle'),
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// "Target Bulan Ini" card. The percentage and reference month come from the
/// repository, so the device date never changes the result.
class _ImpactGoalCard extends StatelessWidget {
  const _ImpactGoalCard({required this.goal});

  final ImpactGoal goal;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final month = goal.month;
    final monthLabel = month == null
        ? null
        : DateFormat.yMMMM(_intlLocale(lang)).format(month);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ringSize = constraints.maxWidth < 260 ? 84.0 : 96.0;

            return Row(
              children: [
                ProgressRing(
                  key: const ValueKey('impact-goal-ring'),
                  value: goal.progress,
                  size: ringSize,
                ),
                const SizedBox(width: AppDimens.padding),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('impact.goal.title'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (monthLabel != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          monthLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        context.tr('impact.goal.progress', {
                          'current': Formatters.number(goal.completed, lang),
                          'target': Formatters.number(goal.target, lang),
                        }),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One of the four 2 x 2 summary cards.
class _ImpactStatCard extends StatelessWidget {
  const _ImpactStatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(description, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _ImpactHistory extends StatelessWidget {
  const _ImpactHistory({required this.months, required this.visibleCount, required this.onLoadMore});
  final List<ImpactContribution> months;
  final int visibleCount;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final newestFirst = months.reversed.toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('impact.history.title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: AppDimens.spacingSM),
      for (final month in newestFirst.take(visibleCount))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(DateFormat.yMMMM(_intlLocale(lang)).format(month.month), style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(context.tr('impact.history.counts', {'reports': '${month.reports}', 'actions': '${month.actions}'})),
          trailing: Text('${Formatters.number(month.wasteKg, lang)} ${context.tr('impact.unit.kg')}', style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () => _showMonth(context, month, lang),
        ),
      if (visibleCount < months.length)
        Center(child: TextButton(onPressed: onLoadMore, child: Text(context.tr('impact.history.more')))),
    ]);
  }

  void _showMonth(BuildContext context, ImpactContribution month, String lang) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(AppDimens.padding, 0, AppDimens.padding, AppDimens.padding),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.tr('impact.history.detail'), style: Theme.of(context).textTheme.titleLarge),
          Text(DateFormat.yMMMM(_intlLocale(lang)).format(month.month), style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: AppDimens.spacingMD),
          _detailLine(context, 'impact.stat.reports', Formatters.number(month.reports, lang)),
          _detailLine(context, 'impact.stat.actions', Formatters.number(month.actions, lang)),
          _detailLine(context, 'impact.stat.waste', '${Formatters.number(month.wasteKg, lang)} ${context.tr('impact.unit.kg')}'),
          _detailLine(context, 'impact.stat.support', Formatters.currency(month.supportAmount, lang)),
          const SizedBox(height: AppDimens.spacingMD),
          OutlinedButton(onPressed: () { Navigator.pop(sheetContext); context.push(Routes.myReports); }, child: Text(context.tr('impact.history.reports'))),
          FilledButton(onPressed: () { Navigator.pop(sheetContext); context.push(Routes.myActions); }, child: Text(context.tr('impact.history.actions'))),
        ]),
      )),
    );
  }

  Widget _detailLine(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingXS),
    child: Row(children: [Expanded(child: Text(context.tr(label))), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]),
  );
}

/// Bar chart for the selected range: reports plus joined actions per month.
class _MonthlyImpactChart extends StatelessWidget {
  const _MonthlyImpactChart({required this.points, required this.months, required this.maxY});

  /// Oldest month first, already filtered by the repository.
  final List<ImpactContribution> points;
  final int months;
  final int maxY;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final interval = math.max(1, (maxY / 4).ceil());
    // Twelve bars need a slimmer rod to stay readable on a 320dp screen.
    final barWidth = points.length > 6 ? 10.0 : 18.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('impact.chart.title'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('impact.chart.subtitle', {'months': '$months'}),
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimens.padding),
            SizedBox(
              key: const ValueKey('impact-monthly-chart'),
              height: 220,
              child: BarChart(
                _chartData(
                  context,
                  lang,
                  maxY.toDouble(),
                  interval.toDouble(),
                  barWidth,
                ),
                duration: const Duration(milliseconds: 240),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartData _chartData(
    BuildContext context,
    String lang,
    double maxY,
    double interval,
    double barWidth,
  ) {
    return BarChartData(
      minY: 0,
      maxY: maxY,
      alignment: BarChartAlignment.spaceAround,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (value) => const FlLine(
          color: AppColors.border,
          strokeWidth: 1,
          dashArray: [4, 4],
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: interval,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  Formatters.number(value, lang),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 28,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= points.length) {
                return const SizedBox.shrink();
              }
              // Twelve labels would collide at 320dp; keep every other month.
              if (points.length > 6 &&
                  index.isEven) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  _monthShort(points[index].month, lang),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => AppColors.oceanDeep,
          tooltipBorderRadius: BorderRadius.circular(8),
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final point = points[group.x];
            return BarTooltipItem(
              context.tr('impact.chart.tooltip', {
                'month': _monthYear(point.month, lang),
                'n': Formatters.number(point.activityCount, lang),
              }),
              const TextStyle(
                color: AppColors.surface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            );
          },
        ),
      ),
      barGroups: [
        for (var i = 0; i < points.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: points[i].activityCount.toDouble(),
                width: barWidth,
                color: AppColors.ocean,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          ),
      ],
    );
  }

  String _monthShort(DateTime month, String lang) =>
      DateFormat.MMM(_intlLocale(lang)).format(month);

  String _monthYear(DateTime month, String lang) =>
      DateFormat.yMMM(_intlLocale(lang)).format(month);
}

/// Card-shaped loading placeholders. No full-screen spinner is used.
class _ImpactLoadingView extends StatelessWidget {
  const _ImpactLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppDimens.padding),
      children: const [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 180, height: 28),
              SizedBox(height: 8),
              Skeleton(width: 260, height: 14),
            ],
          ),
        ),
        SizedBox(height: AppDimens.padding),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SkeletonCard(
            child: Row(
              children: [
                Skeleton(width: 88, height: 88, radius: 44),
                SizedBox(width: AppDimens.padding),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 140, height: 16),
                      SizedBox(height: 8),
                      Skeleton(width: 96, height: 12),
                      SizedBox(height: 8),
                      Skeleton(width: 150, height: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: AppDimens.padding),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SkeletonStatGrid(),
        ),
        SizedBox(height: AppDimens.padding),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Skeleton(width: 180, height: 16),
        ),
        SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: Skeleton(height: 40),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SkeletonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 160, height: 16),
                SizedBox(height: 8),
                Skeleton(width: 220, height: 12),
                SizedBox(height: AppDimens.padding),
                Skeleton(height: 220, radius: 12),
              ],
            ),
          ),
        ),
        SizedBox(height: AppDimens.padding),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SkeletonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 100, height: 16),
                SizedBox(height: 8),
                Skeleton(width: 200, height: 12),
                SizedBox(height: AppDimens.padding),
                Skeleton(height: 56, radius: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonStatGrid extends StatelessWidget {
  const _SkeletonStatGrid();

  @override
  Widget build(BuildContext context) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppDimens.gap,
        crossAxisSpacing: AppDimens.gap,
        mainAxisExtent: 166,
      ),
      children: const [
        _SkeletonStatCard(),
        _SkeletonStatCard(),
        _SkeletonStatCard(),
        _SkeletonStatCard(),
      ],
    );
  }
}

class _SkeletonStatCard extends StatelessWidget {
  const _SkeletonStatCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 32, height: 32, radius: 16),
            Spacer(),
            Skeleton(width: 80, height: 20),
            SizedBox(height: 6),
            Skeleton(width: 104, height: 12),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: child,
      ),
    );
  }
}

String _intlLocale(String lang) => lang == 'en' ? 'en_US' : 'id_ID';
