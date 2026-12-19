import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/progress_bar.dart';
import '../../../shared/widgets/skeleton.dart';
import '../data/transparency_repository.dart';
import '../domain/disbursement.dart';
import 'widgets/disbursement_status_badge.dart';
import 'widgets/transparency_cover.dart';

/// P07 Public Transparency — open to everyone without signing in.
///
/// Shows three tabs:
/// 1. Penyaluran (public disbursement ledger with proof photos)
/// 2. Kantong A (100% program funds)
/// 3. Kantong B (platform operational funds, with CTA to `/donate/platform`)
class TransparencyPage extends StatefulWidget {
  const TransparencyPage({
    super.key,
    this.repository,
    this.showFundTabs = true,
  });

  final bool showFundTabs;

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

  Widget _fundATab(BuildContext context, TransparencyOverview overview) {
    final locale = Localizations.localeOf(context).languageCode;
    return _FundTab(
      coverPhoto: 'interests/coral_reef',
      coverTitle: context.tr('transparency.fundA.total'),
      coverAmount: Formatters.currency(overview.fundATotal, locale),
      title: context.tr('transparency.fundA.title'),
      badgeIcon: Icons.verified_outlined,
      badgeLabel: context.tr('transparency.fundA.badge'),
      summaryTitle: context.tr('transparency.fundA.summaryTitle'),
      primaryLabel: context.tr('transparency.fundA.disbursed'),
      primaryAmount: Formatters.currency(overview.fundADisbursed, locale),
      progress: overview.fundATotal == 0
          ? 0.0
          : overview.fundADisbursed / overview.fundATotal,
      secondaryLabel: context.tr('transparency.fundA.pending'),
      secondaryAmount: Formatters.currency(overview.fundAPending, locale),
      flowTitle: context.tr('transparency.fundA.flowTitle'),
      flowSteps: [
        (
          icon: Icons.volunteer_activism_outlined,
          title: context.tr('transparency.fundA.flowDonate'),
          body: context.tr('transparency.fundA.flowDonateBody'),
        ),
        (
          icon: Icons.account_balance_wallet_outlined,
          title: context.tr('transparency.fundA.flowHold'),
          body: context.tr('transparency.fundA.flowHoldBody'),
        ),
        (
          icon: Icons.handshake_outlined,
          title: context.tr('transparency.fundA.flowDisburse'),
          body: context.tr('transparency.fundA.flowDisburseBody'),
        ),
        (
          icon: Icons.fact_check_outlined,
          title: context.tr('transparency.fundA.flowProof'),
          body: context.tr('transparency.fundA.flowProofBody'),
        ),
      ],
      bannerIcon: Icons.volunteer_activism_outlined,
      bannerTitle: context.tr('transparency.fundA.badge'),
      bannerBody: context.tr('transparency.fundA.body'),
      checkTitle: context.tr('transparency.fundA.checkTitle'),
      checks: [
        context.tr('transparency.fundA.checkDisbursements'),
        context.tr('transparency.fundA.checkProof'),
        context.tr('transparency.fundA.checkSchedule'),
      ],
      ctaKey: const ValueKey('p07-fund-a-explore'),
      ctaLabel: context.tr('transparency.fundA.cta'),
      onCta: () => context.go(Routes.explore),
    );
  }

  Widget _fundBTab(
    BuildContext context,
    TransparencyOverview overview,
    VoidCallback onDonatePlatform,
  ) {
    final locale = Localizations.localeOf(context).languageCode;
    return _FundTab(
      coverPhoto: 'transparency/servers',
      coverTitle: context.tr('transparency.fundB.remaining'),
      coverAmount: Formatters.currency(overview.fundBRemaining, locale),
      title: context.tr('transparency.fundB.title'),
      badgeIcon: Icons.shield_outlined,
      badgeLabel: context.tr('transparency.fundB.badge'),
      summaryTitle: context.tr('transparency.fundB.summaryTitle'),
      primaryLabel: context.tr('transparency.fundB.allocated'),
      primaryAmount: Formatters.currency(overview.fundBAllocated, locale),
      progress: overview.fundBTotal == 0
          ? 0.0
          : overview.fundBAllocated / overview.fundBTotal,
      secondaryLabel: context.tr('transparency.fundB.collected'),
      secondaryAmount: Formatters.currency(overview.fundBTotal, locale),
      flowTitle: context.tr('transparency.fundB.flowTitle'),
      flowSteps: [
        (
          icon: Icons.volunteer_activism_outlined,
          title: context.tr('transparency.fundB.flowSupport'),
          body: context.tr('transparency.fundB.flowSupportBody'),
        ),
        (
          icon: Icons.settings_outlined,
          title: context.tr('transparency.fundB.flowUse'),
          body: context.tr('transparency.fundB.flowUseBody'),
        ),
        (
          icon: Icons.shield_outlined,
          title: context.tr('transparency.fundB.flowSeparate'),
          body: context.tr('transparency.fundB.flowSeparateBody'),
        ),
        (
          icon: Icons.savings_outlined,
          title: context.tr('transparency.fundB.flowReserve'),
          body: context.tr('transparency.fundB.flowReserveBody'),
        ),
      ],
      bannerIcon: Icons.shield_outlined,
      bannerTitle: context.tr('transparency.fundB.badge'),
      bannerBody: context.tr('transparency.fundB.body'),
      checkTitle: context.tr('transparency.fundB.checkTitle'),
      checks: [
        context.tr('transparency.fundB.checkCollected'),
        context.tr('transparency.fundB.checkAllocated'),
        context.tr('transparency.fundB.checkRemaining'),
      ],
      ctaKey: const ValueKey('p07-donate-platform-cta'),
      ctaLabel: context.tr('transparency.fundB.cta'),
      onCta: onDonatePlatform,
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: widget.showFundTabs ? 3 : 1,
      child: Scaffold(
        backgroundColor: context.colorScheme.surfaceContainerLowest,
        appBar: AppPageBar(
          leading: BackButton(
            style: IconButton.styleFrom(side: BorderSide.none),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.profile),
          ),
          title: Padding(
            padding: const EdgeInsetsDirectional.only(end: AppDimens.padding),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(context.tr('transparency.title')),
            ),
          ),
          bottom: !widget.showFundTabs
              ? null
              : TabBar(
                  isScrollable: true,
                  labelPadding: EdgeInsets.symmetric(
                    horizontal: MediaQuery.sizeOf(context).width < 360 ? 6 : 16,
                  ),
                  tabAlignment: TabAlignment.center,
                  tabs: [
                    Tab(text: context.tr('transparency.tab.disbursements')),
                    Tab(text: context.tr('transparency.tab.fundA')),
                    Tab(text: context.tr('transparency.tab.fundB')),
                  ],
                ),
        ),
        body: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: const OfflineBanner(),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: switch (_state) {
                    _LoadState.loading => ListView(
                      padding: const EdgeInsets.all(AppDimens.padding),
                      children: const [
                        Skeleton(height: 128, radius: AppDimens.cardRadius),
                        SizedBox(height: AppDimens.spacingLG),
                        Skeleton(height: 40, radius: AppDimens.spacingSM),
                        SizedBox(height: AppDimens.spacingMD),
                        Skeleton(height: 144, radius: AppDimens.cardRadius),
                        SizedBox(height: AppDimens.spacingMD),
                        Skeleton(height: 144, radius: AppDimens.cardRadius),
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
                          onFilterChanged: (next) =>
                              setState(() => _filter = next),
                          onTapProof: (item) => context.push(
                            Routes.disbursementUrl(item.id),
                            extra: item,
                          ),
                        ),
                        if (widget.showFundTabs) _fundATab(context, _overview!),
                        if (widget.showFundTabs)
                          _fundBTab(context, _overview!, () async {
                            final store = PlatformDonationStore.instance;
                            final before = store.totalAdded;
                            await context.push(Routes.donatePlatform);
                            if (mounted && before != store.totalAdded) {
                              await _load();
                            }
                          }),
                      ],
                    ),
                  },
                ),
              ),
            ),
          ],
        ),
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
    if (overview.disbursements.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        message: context.tr('transparency.empty'),
      );
    }
    return ListView.separated(
      key: const PageStorageKey('p07-ledger'),
      separatorBuilder: (_, index) => index == 0
          ? const SizedBox.shrink()
          : const SizedBox(height: AppDimens.spacingMD),
      padding: const EdgeInsets.all(AppDimens.padding),
      itemCount: items.isEmpty ? 2 : items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: TransparencyCover(
                  photo: 'transparency/coast',
                  title: context.tr('transparency.summaryCount', {
                    'count': Formatters.number(items.length, locale),
                  }),
                  amount: Formatters.currency(
                    items.fold<int>(0, (sum, d) => sum + d.amount),
                    locale,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.public, size: 16, color: AppColors.tealDeep),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.tr('transparency.subtitle'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
              if (DefaultTabController.of(context).length == 1) ...[
                const SizedBox(height: AppDimens.spacingXL),
                Semantics(
                  header: true,
                  child: Text(
                    context.tr('transparency.tab.disbursements'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.35),
                  ),
                ),
              ],
              const SizedBox(height: AppDimens.spacingSM),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: AppDimens.spacingSM,
                  children: [
                    for (final (value, label, icon) in const [
                      (
                        _DisbursementFilter.all,
                        'transparency.filter.all',
                        Icons.list_alt_outlined,
                      ),
                      (
                        _DisbursementFilter.disbursed,
                        'transparency.status.disbursed',
                        Icons.task_alt,
                      ),
                      (
                        _DisbursementFilter.pending,
                        'transparency.status.pending',
                        Icons.schedule,
                      ),
                    ])
                      Builder(
                        builder: (chipContext) => ChoiceChip(
                          padding: const EdgeInsets.all(AppDimens.spacingXS),
                          avatarBoxConstraints: const BoxConstraints.tightFor(
                            width: 22,
                            height: 24,
                          ),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: AppDimens.spacingXS,
                          ),
                          label: Text(context.tr(label)),
                          labelStyle: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: filter == value
                                    ? context.colorScheme.onPrimaryContainer
                                    : context.colorScheme.onSurfaceVariant,
                                fontWeight: filter == value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                          avatar: filter == value ? null : Icon(icon, size: 18),
                          selected: filter == value,
                          showCheckmark: true,
                          selectedColor: context.colorScheme.primaryContainer,
                          onSelected: (_) {
                            Scrollable.of(chipContext).position.ensureVisible(
                              chipContext.findRenderObject()!,
                              alignment: 0.5,
                              duration: Durations.short4,
                            );
                            onFilterChanged(value);
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.spacingMD),
            ],
          );
        }

        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.receipt_long_outlined,
            message: context.tr('transparency.noMatches'),
            actionLabel: context.tr('transparency.filter.all'),
            onAction: () => onFilterChanged(_DisbursementFilter.all),
          );
        }

        final item = items[index - 1];
        return _DisbursementCard(
          item: item,
          locale: locale,
          onTap: () => onTapProof(item),
        );
      },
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
    return Semantics(
      button: true,
      hint: context.tr(
        item.isDisbursed
            ? 'transparency.proofTitle'
            : 'transparency.pendingTitle',
      ),
      child: Card.outlined(
        margin: EdgeInsets.zero,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        color: context.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          side: BorderSide(color: context.colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final photoWidth = (constraints.maxWidth * .32).clamp(
                  0.0,
                  120.0,
                );
                return Stack(
                  fit: StackFit.passthrough,
                  children: [
                    PositionedDirectional(
                      start: 0,
                      top: 0,
                      bottom: 0,
                      width: photoWidth,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: item.activityPhoto.isEmpty
                            ? const Center(
                                child: Icon(Icons.receipt_long_outlined),
                              )
                            : Image.asset(
                                item.activityPhoto,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: photoWidth + AppDimens.spacingMD,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DisbursementStatusBadge(
                            isDisbursed: item.isDisbursed,
                          ),
                          const SizedBox(height: AppDimens.spacingSM),
                          Text(
                            item.category,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                          ),
                          const SizedBox(height: AppDimens.spacingXS),
                          Text(
                            item.executor,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: AppDimens.spacingMD),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              Formatters.currency(item.amount, locale),
                              maxLines: 1,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.oceanDeep,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          Text(
                            context.tr('transparency.dueDate', {
                              'date': Formatters.shortDate(
                                item.dueDate,
                                locale,
                              ),
                            }),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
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
        ),
      ),
    );
  }
}

class _FundTab extends StatelessWidget {
  const _FundTab({
    required this.coverPhoto,
    required this.coverTitle,
    required this.coverAmount,
    required this.title,
    required this.badgeIcon,
    required this.badgeLabel,
    required this.summaryTitle,
    required this.primaryLabel,
    required this.primaryAmount,
    required this.progress,
    required this.secondaryLabel,
    required this.secondaryAmount,
    required this.flowTitle,
    required this.flowSteps,
    required this.bannerIcon,
    required this.bannerTitle,
    required this.bannerBody,
    required this.checkTitle,
    required this.checks,
    required this.ctaKey,
    required this.ctaLabel,
    required this.onCta,
  });

  final String coverPhoto;
  final String coverTitle;
  final String coverAmount;
  final String title;
  final IconData badgeIcon;
  final String badgeLabel;
  final String summaryTitle;
  final String primaryLabel;
  final String primaryAmount;
  final double progress;
  final String secondaryLabel;
  final String secondaryAmount;
  final String flowTitle;
  final List<({IconData icon, String title, String body})> flowSteps;
  final IconData bannerIcon;
  final String bannerTitle;
  final String bannerBody;
  final String checkTitle;
  final List<String> checks;
  final Key ctaKey;
  final String ctaLabel;
  final VoidCallback onCta;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppDimens.padding),
      children: [
        TransparencyCover(
          photo: coverPhoto,
          title: coverTitle,
          amount: coverAmount,
        ),
        const SizedBox(height: AppDimens.spacingLG),
        Text(
          title,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.spacingMD,
              vertical: AppDimens.spacingXS,
            ),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(badgeIcon, size: 18, color: scheme.onPrimaryContainer),
                const SizedBox(width: AppDimens.spacingXS),
                Flexible(
                  child: Text(
                    badgeLabel,
                    style: text.labelLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimens.spacingLG),
        _FundPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                summaryTitle,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      primaryLabel,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.spacingSM,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      Formatters.percent(progress, locale),
                      style: text.labelLarge?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.spacingXS),
              FittedBox(
                alignment: AlignmentDirectional.centerStart,
                fit: BoxFit.scaleDown,
                child: Text(
                  primaryAmount,
                  maxLines: 1,
                  style: text.titleLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              ProgressBar(value: progress, height: 10),
              const SizedBox(height: AppDimens.spacingMD),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: AppDimens.spacingMD),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppDimens.spacingSM,
                runSpacing: AppDimens.spacingXS,
                children: [
                  Text(
                    secondaryLabel,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    secondaryAmount,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.spacingSM),
        _FundPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                flowTitle,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              for (final (index, step) in flowSteps.indexed) ...[
                if (index > 0) const SizedBox(height: AppDimens.spacingMD),
                _FundFlowStep(
                  icon: step.icon,
                  title: step.title,
                  body: step.body,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDimens.spacingMD),
        _InfoBanner(
          icon: bannerIcon,
          title: bannerTitle,
          body: bannerBody,
          color: scheme.onPrimaryContainer,
        ),
        const SizedBox(height: AppDimens.spacingMD),
        _FundPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                checkTitle,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              for (final check in checks) ...[
                const SizedBox(height: AppDimens.spacingSM),
                _FundCheckRow(text: check),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDimens.spacingLG),
        PrimaryButton(
          color: AppColors.coralDeep,
          key: ctaKey,
          label: ctaLabel,
          onPressed: onCta,
        ),
      ],
    );
  }
}

class _FundPanel extends StatelessWidget {
  const _FundPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.padding),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _FundFlowStep extends StatelessWidget {
  const _FundFlowStep({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
        ),
        const SizedBox(width: AppDimens.spacingMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: text.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FundCheckRow extends StatelessWidget {
  const _FundCheckRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_circle_outline, size: 20, color: scheme.primary),
        const SizedBox(width: AppDimens.spacingSM),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String body;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: AppDimens.spacingSM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(body, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
