import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/skeleton.dart';
import '../data/transparency_repository.dart';
import '../domain/disbursement.dart';

/// P07 Public Transparency — open to everyone without signing in.
///
/// Displays three tabs:
/// 1. Penyaluran (public disbursement ledger with proof photos)
/// 2. Kantong A (100% program funds)
/// 3. Kantong B (platform operational funds, with CTA to `/donate/platform`)
class TransparencyPage extends StatefulWidget {
  const TransparencyPage({super.key, this.repository});

  final TransparencyRepository? repository;

  @override
  State<TransparencyPage> createState() => _TransparencyPageState();
}

enum _LoadState { loading, ready, error }

enum _DisbursementFilter { all, disbursed, pending }

class _TransparencyPageState extends State<TransparencyPage> {
  _LoadState _state = _LoadState.loading;
  TransparencyOverview? _overview;
  _DisbursementFilter _filter = _DisbursementFilter.all;

  TransparencyRepository get _repository =>
      widget.repository ?? const MockTransparencyRepository();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _state = _LoadState.loading);
    try {
      final overview = await _repository.loadOverview();
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _state = _LoadState.ready;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _LoadState.error);
    }
  }

  List<Disbursement> _filteredDisbursements(TransparencyOverview overview) {
    return switch (_filter) {
      _DisbursementFilter.all => overview.disbursements,
      _DisbursementFilter.disbursed =>
        overview.disbursements.where((d) => d.isDisbursed).toList(),
      _DisbursementFilter.pending =>
        overview.disbursements.where((d) => !d.isDisbursed).toList(),
    };
  }

  void _showProofDialog(Disbursement item) {
    final locale = Localizations.localeOf(context).languageCode;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('transparency.proofTitle')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.proofPhoto.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  item.proofPhoto,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 120,
                    color: AppColors.background,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppDimens.spacingMD),
            Text(
              item.category,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppDimens.spacingXS),
            Text(
              '${item.executor} · ${Formatters.currency(item.amount, locale)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        actions: [
          if (item.locationId.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: AppDimens.dialogActionMinSize,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.push(Routes.projectDetailUrl(item.locationId));
              },
              child: Text(context.tr('transparency.viewProject')),
            ),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: AppDimens.dialogActionMinSize,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(context.tr('common.close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppPageBar(
          title: Text(context.tr('transparency.title')),
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('transparency.tab.disbursements')),
              Tab(text: context.tr('transparency.tab.fundA')),
              Tab(text: context.tr('transparency.tab.fundB')),
            ],
          ),
        ),
        body: switch (_state) {
          _LoadState.loading => ListView(
              padding: const EdgeInsets.all(AppDimens.padding),
              children: const [
                Skeleton(height: 88, radius: 16),
                SizedBox(height: 12),
                Skeleton(height: 112, radius: 16),
                SizedBox(height: 12),
                Skeleton(height: 112, radius: 16),
              ],
            ),
          _LoadState.error => ErrorState(
              message: context.tr('transparency.error'),
              onRetry: _load,
            ),
          _LoadState.ready => TabBarView(
              children: [
                _DisbursementsTab(
                  overview: _overview!,
                  items: _filteredDisbursements(_overview!),
                  filter: _filter,
                  onFilterChanged: (next) => setState(() => _filter = next),
                  onTapProof: _showProofDialog,
                ),
                _FundATab(overview: _overview!),
                _FundBTab(overview: _overview!),
              ],
            ),
        },
      ),
    );
  }
}

class _DisbursementsTab extends StatelessWidget {
  const _DisbursementsTab({
    required this.overview,
    required this.items,
    required this.filter,
    required this.onFilterChanged,
    required this.onTapProof,
  });

  final TransparencyOverview overview;
  final List<Disbursement> items;
  final _DisbursementFilter filter;
  final ValueChanged<_DisbursementFilter> onFilterChanged;
  final ValueChanged<Disbursement> onTapProof;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.padding),
      children: [
        _InfoBanner(
          icon: Icons.verified_user_outlined,
          title: context.tr('transparency.subtitle'),
          color: AppColors.ocean,
        ),
        const SizedBox(height: AppDimens.spacingMD),
        Wrap(
          spacing: AppDimens.spacingSM,
          children: [
            ChoiceChip(
              label: Text(context.tr('transparency.filter.all')),
              selected: filter == _DisbursementFilter.all,
              onSelected: (_) => onFilterChanged(_DisbursementFilter.all),
            ),
            ChoiceChip(
              label: Text(context.tr('transparency.status.disbursed')),
              selected: filter == _DisbursementFilter.disbursed,
              onSelected: (_) =>
                  onFilterChanged(_DisbursementFilter.disbursed),
            ),
            ChoiceChip(
              label: Text(context.tr('transparency.status.pending')),
              selected: filter == _DisbursementFilter.pending,
              onSelected: (_) => onFilterChanged(_DisbursementFilter.pending),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.spacingMD),
        if (items.isEmpty)
          EmptyState(
            icon: Icons.receipt_long_outlined,
            message: context.tr('transparency.empty'),
          )
        else
          for (final item in items) ...[
            _DisbursementCard(
              item: item,
              locale: locale,
              onTap: () => onTapProof(item),
            ),
            const SizedBox(height: AppDimens.gap),
          ],
      ],
    );
  }
}

class _DisbursementCard extends StatelessWidget {
  const _DisbursementCard({
    required this.item,
    required this.locale,
    required this.onTap,
  });

  final Disbursement item;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor =
        item.isDisbursed ? AppColors.successDeep : AppColors.warningDeep;
    final statusBg = (item.isDisbursed ? AppColors.success : AppColors.warning)
        .withValues(alpha: 0.14);
    final statusLabel = item.isDisbursed
        ? context.tr('transparency.status.disbursed')
        : context.tr('transparency.status.pending');

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.padding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item.proofPhoto.isEmpty
                    ? Container(
                        width: 72,
                        height: 72,
                        color: AppColors.background,
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : Image.asset(
                        item.proofPhoto,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.background,
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: AppDimens.spacingMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.category,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.executor,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Formatters.currency(item.amount, locale),
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: AppColors.oceanDeep,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          context.tr('transparency.dueDate', {
                            'date': Formatters.shortDate(item.dueDate, locale),
                          }),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FundATab extends StatelessWidget {
  const _FundATab({required this.overview});

  final TransparencyOverview overview;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.padding),
      children: [
        _FundSummaryCard(
          badge: context.tr('transparency.fundA.badge'),
          badgeColor: AppColors.tealDeep,
          title: context.tr('transparency.fundA.title'),
          body: context.tr('transparency.fundA.body'),
          rows: [
            _MetricRow(
              label: context.tr('transparency.fundA.total'),
              value: Formatters.currency(overview.fundATotal, locale),
              emphasized: true,
            ),
            _MetricRow(
              label: context.tr('transparency.fundA.disbursed'),
              value: Formatters.currency(overview.fundADisbursed, locale),
            ),
            _MetricRow(
              label: context.tr('transparency.fundA.pending'),
              value: Formatters.currency(overview.fundAPending, locale),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.spacingLG),
        PrimaryButton(
          key: const ValueKey('p07-fund-a-explore'),
          label: context.tr('transparency.fundA.cta'),
          onPressed: () => context.go(Routes.explore),
        ),
      ],
    );
  }
}

class _FundBTab extends StatelessWidget {
  const _FundBTab({required this.overview});

  final TransparencyOverview overview;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.padding),
      children: [
        _FundSummaryCard(
          badge: context.tr('transparency.fundB.badge'),
          badgeColor: AppColors.oceanDeep,
          title: context.tr('transparency.fundB.title'),
          body: context.tr('transparency.fundB.body'),
          rows: [
            _MetricRow(
              label: context.tr('transparency.fundB.collected'),
              value: Formatters.currency(overview.fundBTotal, locale),
              emphasized: true,
            ),
            _MetricRow(
              label: context.tr('transparency.fundB.allocated'),
              value: Formatters.currency(overview.fundBAllocated, locale),
            ),
            _MetricRow(
              label: context.tr('transparency.fundB.remaining'),
              value: Formatters.currency(overview.fundBRemaining, locale),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.spacingLG),
        PrimaryButton(
          key: const ValueKey('p07-donate-platform-cta'),
          label: context.tr('transparency.fundB.cta'),
          onPressed: () => context.push(Routes.donatePlatform),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.spacingMD),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppDimens.spacingSM),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FundSummaryCard extends StatelessWidget {
  const _FundSummaryCard({
    required this.badge,
    required this.badgeColor,
    required this.title,
    required this.body,
    required this.rows,
  });

  final String badge;
  final Color badgeColor;
  final String title;
  final String body;
  final List<_MetricRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppDimens.spacingXS),
            Text(
              body,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const Divider(height: AppDimens.spacingXL),
            for (final row in rows) ...[
              row,
              if (row != rows.last) const SizedBox(height: AppDimens.spacingSM),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: emphasized ? AppColors.oceanDeep : AppColors.textPrimary,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
