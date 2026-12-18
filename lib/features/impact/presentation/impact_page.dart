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
import '../../../shared/widgets/contribution_badge.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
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

    final points = overview.chartFor(_months);
    final rangeSummary = overview.summaryFor(_months);
    final periodRange = points.isEmpty
        ? ''
        : '${_formatMonthYearShort(points.first.month, lang)} – '
              '${_formatMonthYearShort(points.last.month, lang)}';
    final maxCount = overview.months.fold<int>(
      1,
      (maxCount, point) => math.max(maxCount, point.activityCount),
    );
    return ListView(
      padding: const EdgeInsets.all(AppDimens.padding),
      children: [
        _ImpactGreeting(name: name),
        const SizedBox(height: AppDimens.padding),
        _ImpactSummary(
          summary: rangeSummary,
          lang: lang,
          monthCount: points.length,
          periodRange: periodRange,
        ),
        const SizedBox(height: AppDimens.padding),
        _MonthlyImpactChart(
          points: points,
          months: _months,
          maxMonths: math.max(3, overview.months.length),
          periodRange: periodRange,
          onRangeChanged: (months) => setState(() => _months = months),
          maxY: maxCount,
        ),
        const SizedBox(height: AppDimens.padding),
        _ImpactGoalCard(goal: overview.goal),
        const SizedBox(height: AppDimens.padding),
        _ContributionBadges(summary: overview.summary),
        const SizedBox(height: AppDimens.padding),
        _ImpactHistory(
          months: overview.months,
          visibleCount: _historyCount,
          onLoadMore: () =>
              setState(() => _historyCount = overview.months.length),
        ),
      ],
    );
  }
}

class _ImpactSummary extends StatelessWidget {
  const _ImpactSummary({
    required this.summary,
    required this.lang,
    required this.monthCount,
    required this.periodRange,
  });

  final ImpactSummary summary;
  final String lang;
  final int monthCount;
  final String periodRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final periodLabel = periodRange.isEmpty
        ? context.tr('impact.summary.period', {
            'months': Formatters.number(monthCount, lang),
          })
        : context.tr('impact.summary.periodRange', {
            'months': Formatters.number(monthCount, lang),
            'range': periodRange,
          });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const ValueKey('impact-hero-waste-card'),
          margin: EdgeInsets.zero,
          color: colors.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: BorderSide(color: colors.primary.withValues(alpha: 0.2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.recycling_rounded,
                      color: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: AppDimens.spacingSM),
                    Expanded(
                      child: Text(
                        context.tr('impact.stat.waste'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.spacingSM),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${Formatters.number(summary.wasteKg, lang)} ${context.tr('impact.unit.kg')}',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.spacingXS),
                Text(
                  context.tr('impact.stat.waste.description'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppDimens.spacingSM),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.spacingSM,
                    vertical: AppDimens.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    periodLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        Card(
          key: const ValueKey('impact-supporting-summary-card'),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('impact.summary.achievementLabel'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDimens.spacingSM),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    final stackTiles =
                        constraints.maxWidth < 280 || textScale >= 1.35;
                    final reportsTile = _SupportingMetricTile(
                      key: const ValueKey('impact-stat-reports'),
                      icon: Icons.assignment_turned_in_outlined,
                      iconColor: AppColors.oceanDeep,
                      label: context.tr('impact.stat.reports'),
                      value: Formatters.number(summary.reports, lang),
                      description: context.tr(
                        'impact.stat.reports.description',
                      ),
                    );
                    final actionsTile = _SupportingMetricTile(
                      key: const ValueKey('impact-stat-actions'),
                      icon: Icons.groups_2_outlined,
                      iconColor: AppColors.tealDeep,
                      label: context.tr('impact.stat.actions'),
                      value: Formatters.number(summary.actions, lang),
                      description: context.tr(
                        'impact.stat.actions.description',
                      ),
                    );
                    if (stackTiles) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          reportsTile,
                          const SizedBox(height: AppDimens.spacingSM),
                          actionsTile,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: reportsTile),
                          const SizedBox(width: AppDimens.spacingSM),
                          Expanded(child: actionsTile),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppDimens.spacingMD),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: AppDimens.spacingMD),
                _SupportContextRow(
                  key: const ValueKey('impact-stat-support'),
                  contextLabel: context.tr('impact.summary.contextLabel'),
                  label: context.tr('impact.stat.support'),
                  description: context.tr('impact.stat.support.description'),
                  value: Formatters.currency(summary.supportAmount, lang),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportingMetricTile extends StatelessWidget {
  const _SupportingMetricTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.description,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingMD),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: AppDimens.spacingXS),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimens.spacingXS),
          Text(
            description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportContextRow extends StatelessWidget {
  const _SupportContextRow({
    super.key,
    required this.contextLabel,
    required this.label,
    required this.description,
    required this.value,
  });

  final String contextLabel;
  final String label;
  final String description;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stacked = constraints.maxWidth < 260 || textScale >= 1.35;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contextLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        );
        final amount = Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.oceanDeep,
          ),
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.volunteer_activism_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppDimens.spacingSM),
                  Expanded(child: heading),
                ],
              ),
              const SizedBox(height: AppDimens.spacingSM),
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: amount,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.volunteer_activism_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppDimens.spacingSM),
            Expanded(child: heading),
            const SizedBox(width: AppDimens.spacingSM),
            amount,
          ],
        );
      },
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
    const icons = [
      Icons.flag_outlined,
      Icons.assignment_turned_in_outlined,
      Icons.groups_2_outlined,
    ];
    const keys = [
      'impact_badge_first_report',
      'impact_badge_five_reports',
      'impact_badge_action',
    ];
    const requirementKeys = [
      'impact_badge_first_requirement',
      'impact_badge_five_requirement',
      'impact_badge_action_requirement',
    ];
    final unlocked = earned.where((badge) => badge.unlocked).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('impact_badges_title'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppDimens.spacingXS),
        Text(
          context.tr('impact.badges.summary', {
            'unlocked': '$unlocked',
            'total': '${earned.length}',
          }),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        for (var i = 0; i < earned.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.spacingSM),
          ContributionBadge(
            name: context.tr(keys[i]),
            icon: icons[i],
            unlocked: earned[i].unlocked,
            current: earned[i].current,
            target: earned[i].target,
            requirement: context.tr(requirementKeys[i]),
            openLabel: context.tr('impact_badge_open'),
            lockedLabel: context.tr('impact_badge_locked'),
          ),
        ],
      ],
    );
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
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

class _ImpactHistory extends StatelessWidget {
  const _ImpactHistory({
    required this.months,
    required this.visibleCount,
    required this.onLoadMore,
  });
  final List<ImpactContribution> months;
  final int visibleCount;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final newestFirst = months.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('impact.history.title'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        for (final month in newestFirst.take(visibleCount))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              DateFormat.yMMMM(_intlLocale(lang)).format(month.month),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              context.tr('impact.history.counts', {
                'reports': '${month.reports}',
                'actions': '${month.actions}',
              }),
            ),
            trailing: Text(
              '${Formatters.number(month.wasteKg, lang)} ${context.tr('impact.unit.kg')}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            onTap: () => _showMonth(context, month, lang),
          ),
        if (visibleCount < months.length)
          Center(
            child: TextButton(
              onPressed: onLoadMore,
              child: Text(context.tr('impact.history.more')),
            ),
          ),
      ],
    );
  }

  void _showMonth(BuildContext context, ImpactContribution month, String lang) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            0,
            AppDimens.padding,
            AppDimens.padding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('impact.history.detail'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                DateFormat.yMMMM(_intlLocale(lang)).format(month.month),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              _detailLine(
                context,
                'impact.stat.reports',
                Formatters.number(month.reports, lang),
              ),
              _detailLine(
                context,
                'impact.stat.actions',
                Formatters.number(month.actions, lang),
              ),
              _detailLine(
                context,
                'impact.stat.waste',
                '${Formatters.number(month.wasteKg, lang)} ${context.tr('impact.unit.kg')}',
              ),
              _detailLine(
                context,
                'impact.stat.support',
                Formatters.currency(month.supportAmount, lang),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  context.push(Routes.myReports);
                },
                child: Text(context.tr('impact.history.reports')),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  context.push(Routes.myActions);
                },
                child: Text(context.tr('impact.history.actions')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLine(BuildContext context, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingXS),
        child: Row(
          children: [
            Expanded(child: Text(context.tr(label))),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

/// Bar chart for the selected range: reports plus joined actions per month.
class _MonthlyImpactChart extends StatelessWidget {
  const _MonthlyImpactChart({
    required this.points,
    required this.months,
    required this.maxMonths,
    required this.periodRange,
    required this.maxY,
    required this.onRangeChanged,
  });

  /// Oldest month first, already filtered by the repository.
  final List<ImpactContribution> points;
  final int months;
  final int maxMonths;
  final String periodRange;
  final int maxY;
  final ValueChanged<int> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final interval = math.max(1, (maxY / 4).ceil());
    // Twelve bars need a slimmer rod to stay readable on a 320dp screen.
    final barWidth = points.length > 6 ? 10.0 : 18.0;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final axisScale = textScale.clamp(1.0, 1.4);
    final totalContributions = points.fold<int>(
      0,
      (sum, point) => sum + point.activityCount,
    );
    final avgRaw = points.isEmpty ? 0.0 : totalContributions / points.length;
    final avgRounded = (avgRaw * 10).round() / 10;
    final avgFormatted = NumberFormat(
      '#,##0.#',
      _intlLocale(lang),
    ).format(avgRounded);
    final peakPoint = points.isEmpty
        ? null
        : points.reduce(
            (best, item) =>
                item.activityCount >= best.activityCount ? item : best,
          );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('impact.chart.title'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr('impact.chart.measure'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.spacingMD,
                vertical: AppDimens.spacingSM,
              ),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                spacing: AppDimens.spacingSM,
                runSpacing: AppDimens.spacingXS,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    context.tr('impact.range.lastMonths', {
                      'months': Formatters.number(points.length, lang),
                    }),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.oceanDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (periodRange.isNotEmpty)
                    Text(
                      periodRange,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (maxMonths > 3) ...[
              const SizedBox(height: AppDimens.spacingXS),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  showValueIndicator: ShowValueIndicator.never,
                ),
                child: Slider(
                  min: 3,
                  max: maxMonths.toDouble(),
                  divisions: maxMonths - 3,
                  value: months.clamp(3, maxMonths).toDouble(),
                  semanticFormatterCallback: (value) => context.tr(
                    'impact.range.lastMonths',
                    {'months': '${value.round()}'},
                  ),
                  onChanged: (value) => onRangeChanged(value.round()),
                ),
              ),
            ],
            const SizedBox(height: AppDimens.spacingSM),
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
                  leftReservedSize: 30.0 * axisScale,
                  bottomReservedSize: 28.0 * axisScale,
                ),
                duration: const Duration(milliseconds: 240),
              ),
            ),
            if (points.isNotEmpty) ...[
              const SizedBox(height: AppDimens.padding),
              _ChartRangeSummary(
                key: const ValueKey('impact-chart-range-summary'),
                totalLabel: context.tr('impact.chart.summary.total'),
                totalValue: context.tr('impact.chart.summary.totalValue', {
                  'count': Formatters.number(totalContributions, lang),
                }),
                averageLabel: context.tr('impact.chart.summary.average'),
                averageValue: context.tr('impact.chart.summary.averageValue', {
                  'value': avgFormatted,
                }),
                peakLabel: context.tr('impact.chart.summary.peak'),
                peakValue: context.tr('impact.chart.summary.peakValue', {
                  'month': _monthYear(peakPoint!.month, lang),
                  'count': Formatters.number(peakPoint.activityCount, lang),
                }),
              ),
            ],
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
    double barWidth, {
    required double leftReservedSize,
    required double bottomReservedSize,
  }) {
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
            reservedSize: leftReservedSize,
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
            reservedSize: bottomReservedSize,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= points.length) {
                return const SizedBox.shrink();
              }
              // Twelve labels would collide at 320dp; keep every other month.
              if (points.length > 6 && index.isEven) {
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

class _ChartRangeSummary extends StatelessWidget {
  const _ChartRangeSummary({
    super.key,
    required this.totalLabel,
    required this.totalValue,
    required this.averageLabel,
    required this.averageValue,
    required this.peakLabel,
    required this.peakValue,
  });

  final String totalLabel;
  final String totalValue;
  final String averageLabel;
  final String averageValue;
  final String peakLabel;
  final String peakValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingMD),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChartSummaryRow(label: totalLabel, value: totalValue),
          const Divider(height: AppDimens.spacingMD, color: AppColors.border),
          _ChartSummaryRow(label: averageLabel, value: averageValue),
          const Divider(height: AppDimens.spacingMD, color: AppColors.border),
          _ChartSummaryRow(label: peakLabel, value: peakValue),
        ],
      ),
    );
  }
}

class _ChartSummaryRow extends StatelessWidget {
  const _ChartSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stacked = constraints.maxWidth < 250 || textScale >= 1.35;
        final labelText = Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        );
        final valueText = Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              labelText,
              const SizedBox(height: 2),
              valueText,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: labelText),
            const SizedBox(width: AppDimens.spacingSM),
            valueText,
          ],
        );
      },
    );
  }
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 150, height: 16),
                SizedBox(height: 10),
                Skeleton(width: 140, height: 34),
                SizedBox(height: 8),
                Skeleton(width: 220, height: 12),
              ],
            ),
          ),
        ),
        SizedBox(height: AppDimens.spacingSM),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppDimens.padding),
          child: _SkeletonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 140, height: 12),
                SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Skeleton(height: 84, radius: 12)),
                    SizedBox(width: AppDimens.spacingSM),
                    Expanded(child: Skeleton(height: 84, radius: 12)),
                  ],
                ),
                SizedBox(height: 12),
                Skeleton(height: 44, radius: 12),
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
                Skeleton(width: 160, height: 16),
                SizedBox(height: 8),
                Skeleton(width: 220, height: 12),
                SizedBox(height: 12),
                Skeleton(height: 40, radius: 12),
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

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: child,
      ),
    );
  }
}

String _formatMonthYearShort(DateTime month, String lang) =>
    DateFormat.yMMM(_intlLocale(lang)).format(month);

String _intlLocale(String lang) => lang == 'en' ? 'en_US' : 'id_ID';
