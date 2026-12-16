import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/login_prompt_card.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../impact/data/impact_repository.dart';
import '../../impact/domain/impact_overview.dart';

/// P17 Profile — account information and the existing transition shortcuts.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.identityLoader, this.impactRepository});

  /// Optional seam used by tests to drive the header's loading, error and retry
  /// states deterministically. Production reads through [AuthRepository].
  final Future<AccountIdentity> Function()? identityLoader;

  /// Optional seam for the contribution summary. Production reuses the same
  /// P09 mock repository as Dampakku so both pages report identical totals.
  final ImpactRepository? impactRepository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late bool _signedIn;
  Future<AccountIdentity>? _identityFuture;

  // Loaded separately from the header: a failed totals read must never hide
  // the account card that already rendered.
  ImpactSummary? _summary;
  _SummaryStatus _summaryStatus = _SummaryStatus.loading;
  int _summaryRequestId = 0;

  ImpactRepository get _impactRepository =>
      widget.impactRepository ?? const MockImpactRepository();

  @override
  void initState() {
    super.initState();
    _signedIn = AuthController.instance.signedIn;
    if (_signedIn) {
      _identityFuture = _readIdentity();
      _loadSummary();
    }
    AuthController.instance.addListener(_handleSessionChanged);
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_handleSessionChanged);
    super.dispose();
  }

  Future<AccountIdentity> _readIdentity() async {
    final loader = widget.identityLoader;
    if (loader != null) return loader();

    final repository = AuthRepository.instance;
    final values = await Future.wait<String?>([
      repository.readDisplayName(),
      repository.readIdentifier(),
    ]);
    return AccountIdentity(displayName: values[0], identifier: values[1]);
  }

  void _handleSessionChanged() {
    final signedIn = AuthController.instance.signedIn;
    if (_signedIn == signedIn) return;

    // ListenableBuilder rebuilds the page for this same notification. Replace
    // the Future here so FutureBuilder cannot retain the previous account.
    _signedIn = signedIn;
    _identityFuture = signedIn ? _readIdentity() : null;
    if (signedIn) {
      _loadSummary();
    } else {
      // Drop the previous account's totals; the next sign-in starts loading.
      _summaryRequestId++;
      _summary = null;
      _summaryStatus = _SummaryStatus.loading;
    }
  }

  void _retryIdentity() {
    if (!AuthController.instance.signedIn) return;
    final future = _readIdentity();
    // Block body: an arrow closure would return the Future to setState().
    setState(() {
      _identityFuture = future;
    });
  }

  Future<void> _loadSummary() async {
    final requestId = ++_summaryRequestId;
    setState(() {
      _summary = null;
      _summaryStatus = _SummaryStatus.loading;
    });

    try {
      final overview = await _impactRepository.getOverview();
      if (!mounted || requestId != _summaryRequestId) return;
      setState(() {
        _summary = overview.summary;
        _summaryStatus = _SummaryStatus.ready;
      });
    } catch (_) {
      if (!mounted || requestId != _summaryRequestId) return;
      setState(() {
        _summary = null;
        _summaryStatus = _SummaryStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageBar(title: Text(context.tr('nav.profile'))),
      body: ListenableBuilder(
        listenable: AuthController.instance,
        builder: (context, _) {
          // Read inside the builder: the shell keeps this tab alive, so an
          // outer value would stay stale after signing in or out.
          final signedIn = AuthController.instance.signedIn;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimens.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (signedIn)
                  FutureBuilder<AccountIdentity>(
                    future: _identityFuture,
                    builder: (context, snapshot) {
                      // Checked first: retrying keeps the previous error on the
                      // snapshot, so a pending read must win to show the
                      // skeleton instead of the stale error.
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const _AccountHeaderSkeleton();
                      }
                      if (snapshot.hasError) {
                        return Card(
                          key: const ValueKey('profile-account-error'),
                          child: ErrorState(
                            message: context.tr('profile.account.loadError'),
                            onRetry: _retryIdentity,
                          ),
                        );
                      }

                      final identity = snapshot.data;
                      if (identity == null) {
                        return const _AccountHeaderSkeleton();
                      }
                      return _AccountHeader(identity: identity);
                    },
                  )
                else
                  LoginPromptCard(
                    returnLocation: Routes.profile,
                    title: context.tr('profile.guest.title'),
                    body: context.tr('profile.guest.body'),
                  ),
                if (signedIn) ...[
                  const SizedBox(height: AppDimens.spacingLG),
                  _ContributionSummarySection(
                    status: _summaryStatus,
                    summary: _summary,
                    onRetry: _loadSummary,
                  ),
                ],
                const SizedBox(height: AppDimens.spacingLG),
                const _ShortcutSection(),
                const SizedBox(height: AppDimens.spacingLG),
                const _SettingsMenuCard(),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Account data rendered by the header; re-read when the session changes.
class AccountIdentity {
  const AccountIdentity({this.displayName, this.identifier});

  final String? displayName;
  final String? identifier;
}

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.identity});

  final AccountIdentity identity;

  String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    return words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final storedName = identity.displayName?.trim();
    final hasName = storedName != null && storedName.isNotEmpty;
    final name = hasName
        ? storedName
        : context.tr('profile.account.fallbackName');
    final contact = identity.identifier?.trim();

    final contactText = contact ?? '';
    final hasContact = contactText.isNotEmpty;
    // At large accessibility text sizes a 72 dp avatar beside the text leaves
    // too little room: the name breaks mid-word. Above 140% the card stacks
    // avatar over identity so both keep their full width.
    final stackIdentity = MediaQuery.textScalerOf(context).scale(1) > 1.4;

    final avatar = Semantics(
      container: true,
      label: context.tr('profile.account.avatarLabel', {'name': name}),
      child: ExcludeSemantics(
        child: CircleAvatar(
          radius: 36,
          backgroundColor: context.colorScheme.primaryContainer,
          foregroundColor: context.colorScheme.onPrimaryContainer,
          child: hasName
              ? Text(
                  _initials(storedName),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                )
              : const Icon(Icons.person, size: 36),
        ),
      ),
    );

    final contactRow = hasContact
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppDimens.spacingXS / 2),
                child: Icon(
                  contactText.contains('@')
                      ? Icons.mail_outline
                      : Icons.phone_outlined,
                  size: 18,
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppDimens.spacingSM),
              Expanded(
                child: Text(
                  contactText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          )
        : null;

    Widget nameBlock({required bool withContact}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (withContact && contactRow != null) ...[
          const SizedBox(height: AppDimens.spacingSM),
          contactRow,
        ],
      ],
    );

    final avatarRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar,
        const SizedBox(width: AppDimens.spacingLG),
        Expanded(child: nameBlock(withContact: true)),
      ],
    );

    return Card(
      key: const ValueKey('profile-account-card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: BorderSide(color: context.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.padding),
        child: stackIdentity
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatar,
                  const SizedBox(height: AppDimens.spacingMD),
                  nameBlock(withContact: true),
                ],
              )
            : avatarRow,
      ),
    );
  }
}

class _AccountHeaderSkeleton extends StatelessWidget {
  const _AccountHeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('profile.account.loading'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Card(
          key: const ValueKey('profile-account-loading'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: BorderSide(color: context.colorScheme.outlineVariant),
          ),
          child: const Padding(
            padding: EdgeInsets.all(AppDimens.padding),
            child: Row(
              children: [
                Skeleton(width: 72, height: 72, radius: 36),
                SizedBox(width: AppDimens.spacingLG),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(height: 24),
                      SizedBox(height: AppDimens.spacingMD),
                      FractionallySizedBox(
                        widthFactor: 0.7,
                        alignment: Alignment.centerLeft,
                        child: Skeleton(height: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _SummaryStatus { loading, ready, error }

ShapeBorder _summaryCardShape(BuildContext context) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppDimens.cardRadius),
  side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
);

/// Three cards share a row; above 140% text they wrap to two per row so the
/// numbers and labels stay readable on a 360 dp phone.
int _statCardsPerRow(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 3;

List<Widget> _statRows(BuildContext context, List<Widget> cards) {
  final perRow = _statCardsPerRow(context);
  final rows = <Widget>[];

  for (var start = 0; start < cards.length; start += perRow) {
    if (start > 0) rows.add(const SizedBox(height: AppDimens.gap));
    rows.add(
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var slot = 0; slot < perRow; slot++) ...[
              if (slot > 0) const SizedBox(width: AppDimens.gap),
              Expanded(
                child: start + slot < cards.length
                    ? cards[start + slot]
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  return rows;
}

/// Ringkasan Kontribusi — the signed-in user's lifetime totals.
///
/// The numbers come from [ImpactRepository] (the same source Dampakku uses),
/// loaded independently from the account header. Signed-out users never see
/// this section; the guest prompt from the header stays in place instead.
class _ContributionSummarySection extends StatelessWidget {
  const _ContributionSummarySection({
    required this.status,
    required this.summary,
    required this.onRetry,
  });

  final _SummaryStatus status;
  final ImpactSummary? summary;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      key: const ValueKey('profile-contribution-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('profile.summary.title'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr('profile.summary.subtitle'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppDimens.spacingMD),
        if (status == _SummaryStatus.ready && summary != null)
          _ContributionStatCards(summary: summary!)
        else if (status == _SummaryStatus.error)
          Card(
            key: const ValueKey('profile-summary-error'),
            shape: _summaryCardShape(context),
            child: ErrorState(
              message: context.tr('profile.summary.loadError'),
              onRetry: onRetry,
            ),
          )
        else
          const _ContributionSummarySkeleton(),
      ],
    );
  }
}

class _ContributionStatCards extends StatelessWidget {
  const _ContributionStatCards({required this.summary});

  final ImpactSummary summary;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _statRows(context, [
        _ContributionStatCard(
          key: const ValueKey('profile-summary-support'),
          icon: Icons.volunteer_activism_outlined,
          color: AppColors.oceanDeep,
          value: Formatters.currency(summary.supportAmount, lang),
          label: context.tr('profile.summary.support'),
        ),
        _ContributionStatCard(
          key: const ValueKey('profile-summary-actions'),
          icon: Icons.groups_2_outlined,
          color: AppColors.teal,
          value: Formatters.number(summary.actions, lang),
          label: context.tr('profile.summary.actions'),
        ),
        _ContributionStatCard(
          key: const ValueKey('profile-summary-reports'),
          icon: Icons.assignment_turned_in_outlined,
          color: AppColors.ocean,
          value: Formatters.number(summary.reports, lang),
          label: context.tr('profile.summary.reports'),
        ),
      ]),
    );
  }
}

class _ContributionStatCard extends StatelessWidget {
  const _ContributionStatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;

  /// Already formatted for the active locale: Rupiah for support, a plain
  /// count for actions and reports.
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      shape: _summaryCardShape(context),
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.spacingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
            const SizedBox(height: AppDimens.spacingSM),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContributionSummarySkeleton extends StatelessWidget {
  const _ContributionSummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('profile.summary.loading'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          key: const ValueKey('profile-summary-loading'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _statRows(context, const [
            _ContributionStatSkeleton(),
            _ContributionStatSkeleton(),
            _ContributionStatSkeleton(),
          ]),
        ),
      ),
    );
  }
}

class _ContributionStatSkeleton extends StatelessWidget {
  const _ContributionStatSkeleton();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: _summaryCardShape(context),
      child: const Padding(
        padding: EdgeInsets.all(AppDimens.spacingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 32, height: 32, radius: 16),
            SizedBox(height: AppDimens.spacingSM),
            Skeleton(width: 52, height: 18),
            SizedBox(height: 6),
            Skeleton(width: 64, height: 11),
          ],
        ),
      ),
    );
  }
}

/// One row inside a shortcut group card.
class _ShortcutItem {
  const _ShortcutItem({
    required this.id,
    required this.icon,
    required this.labelKey,
    required this.route,
  });

  /// Stable widget key (`profile-shortcut-*`) used by tests.
  final String id;
  final IconData icon;
  final String labelKey;
  final String route;
}

class _ShortcutGroup {
  const _ShortcutGroup({required this.titleKey, required this.items});

  final String titleKey;
  final List<_ShortcutItem> items;
}

const _shortcutGroups = <_ShortcutGroup>[
  _ShortcutGroup(
    titleKey: 'profile.group.contribution',
    items: [
      _ShortcutItem(
        id: 'profile-shortcut-reports',
        icon: Icons.description_outlined,
        labelKey: 'profile.shortcut.reports',
        route: Routes.myReports,
      ),
      _ShortcutItem(
        id: 'profile-shortcut-actions',
        icon: Icons.event_available_outlined,
        labelKey: 'profile.shortcut.actions',
        route: Routes.actionAgenda,
      ),
      _ShortcutItem(
        id: 'profile-shortcut-report',
        icon: Icons.add_a_photo_outlined,
        labelKey: 'report_title',
        route: Routes.report,
      ),
    ],
  ),
  _ShortcutGroup(
    titleKey: 'profile.group.other',
    items: [
      _ShortcutItem(
        id: 'profile-shortcut-interests',
        icon: Icons.tune,
        labelKey: 'profile.shortcut.interests',
        route: Routes.interests,
      ),
      _ShortcutItem(
        id: 'profile-shortcut-notifications',
        icon: Icons.notifications_outlined,
        labelKey: 'profile.shortcut.notifications',
        route: Routes.notifications,
      ),
      _ShortcutItem(
        id: 'profile-shortcut-transparency',
        icon: Icons.account_balance_outlined,
        labelKey: 'profile.shortcut.transparency',
        route: Routes.transparency,
      ),
      _ShortcutItem(
        id: 'profile-shortcut-learn',
        icon: Icons.menu_book_outlined,
        labelKey: 'profile.shortcut.learn',
        route: Routes.learn,
      ),
    ],
  ),
];

/// Opens one shortcut row.
///
/// Laporan Saya, Lapor Temuan, Minat, Notifikasi and Belajar are regular pages
/// registered with a root navigator key, so they push above the shell: the
/// Profil tab stays underneath and the page gets a back button.
///
/// Agenda Aksi is different: `/actions` is a branch of the
/// [StatefulShellRoute] itself. Pushing a shell branch stacks a second shell
/// page (the bottom bar keeps highlighting Profil while the Aksi page shows,
/// a back arrow appears on a tab page, and the router location stays
/// `/profile`), so the tab is switched with `go` instead: the Aksi tab is
/// selected in the single bottom bar, the Profil tab and its scroll position
/// stay alive, and no nested shell is created.
void _openShortcut(BuildContext context, String route) {
  if (route == Routes.actionAgenda) {
    context.go(route);
    return;
  }
  context.push(route);
}

/// Entry point to the dedicated Settings page (P17).
///
/// Settings content never renders inside Profil: the whole row is one tap
/// target that pushes `/settings`, which slides in from the bottom and leaves
/// the Profil tab, its scroll offset and the bottom bar untouched.
class _SettingsMenuCard extends StatelessWidget {
  const _SettingsMenuCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: _summaryCardShape(context),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: const ValueKey('profile-settings-menu'),
        onTap: () => context.push(Routes.settings),
        leading: Icon(
          Icons.settings_outlined,
          color: theme.colorScheme.primary,
        ),
        title: Text(
          context.tr('settings.title'),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          context.tr('settings.menu.description'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Pintasan — two grouped cards, Kontribusiku and Lainnya.
///
/// Rendered for guests too: every destination owns its own login requirement,
/// so no row is disabled here.
class _ShortcutSection extends StatelessWidget {
  const _ShortcutSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      key: const ValueKey('profile-shortcuts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('profile.shortcuts.title'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        for (final group in _shortcutGroups) ...[
          const SizedBox(height: AppDimens.spacingMD),
          Padding(
            padding: const EdgeInsets.only(left: AppDimens.spacingXS),
            child: Text(
              context.tr(group.titleKey),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          _ShortcutGroupCard(group: group),
        ],
      ],
    );
  }
}

class _ShortcutGroupCard extends StatelessWidget {
  const _ShortcutGroupCard({required this.group});

  final _ShortcutGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: _summaryCardShape(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < group.items.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: theme.colorScheme.outlineVariant,
              ),
            _ShortcutTile(item: group.items[index]),
          ],
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({required this.item});

  final _ShortcutItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      key: ValueKey(item.id),
      minTileHeight: 56,
      leading: Icon(item.icon, color: theme.colorScheme.primary),
      title: Text(
        context.tr(item.labelKey),
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: () => _openShortcut(context, item.route),
    );
  }
}
