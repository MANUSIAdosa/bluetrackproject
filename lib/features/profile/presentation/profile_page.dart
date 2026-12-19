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
import '../../settings/presentation/widgets/settings_group.dart';

/// P17 Profile — account card, then three groups: Dukungan dana (signed in),
/// Aksi lingkungan and Lainnya. Preferences such as interests live in
/// Pengaturan, reached from the last row of Lainnya.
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

          // Same 840dp column as AppPageBar, so the title lines up on web.
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: SingleChildScrollView(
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
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _AccountHeaderSkeleton();
                          }
                          if (snapshot.hasError) {
                            return Card(
                              key: const ValueKey('profile-account-error'),
                              child: ErrorState(
                                message: context.tr(
                                  'profile.account.loadError',
                                ),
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
                    if (signedIn && _summaryStatus == _SummaryStatus.error) ...[
                      const SizedBox(height: AppDimens.spacingLG),
                      Card(
                        key: const ValueKey('profile-summary-error'),
                        shape: _cardShape(context),
                        child: ErrorState(
                          message: context.tr('profile.summary.loadError'),
                          onRetry: _loadSummary,
                        ),
                      ),
                    ],
                    if (signedIn) ...[
                      const SizedBox(height: AppDimens.spacingXL),
                      _SupportGroup(status: _summaryStatus, summary: _summary),
                    ],
                    const SizedBox(height: AppDimens.spacingXL),
                    _ActionGroup(
                      signedIn: signedIn,
                      status: _summaryStatus,
                      summary: _summary,
                    ),
                    const SizedBox(height: AppDimens.spacingXL),
                    const _OtherGroup(),
                  ],
                ),
              ),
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

ShapeBorder _cardShape(BuildContext context) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppDimens.cardRadius),
  side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
);

/// One labelled figure from the contribution summary. While the summary
/// loads the figure is a skeleton; after an error it shows a dash, and the
/// error card above the groups offers the retry.
class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.label,
    required this.value,
    required this.status,
  });

  final String label;
  final String? value;
  final _SummaryStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppDimens.spacingXS),
        if (status == _SummaryStatus.loading)
          const Skeleton(width: 72, height: 24)
        else
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value ?? '–',
              maxLines: 1,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    );
  }
}

/// Rows of one group card, separated by hairlines.
List<Widget> _divided(BuildContext context, List<Widget> rows) => [
  for (var i = 0; i < rows.length; i++) ...[
    if (i > 0)
      Divider(
        height: 1,
        thickness: 1,
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    rows[i],
  ],
];

/// Dukungan dana — the lifetime support total next to the way to see what it
/// achieved. Signed-in only: guests have no total to show.
class _SupportGroup extends StatelessWidget {
  const _SupportGroup({required this.status, required this.summary});

  final _SummaryStatus status;
  final ImpactSummary? summary;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final amount = summary?.supportAmount;

    return SettingsGroup(
      key: const ValueKey('profile-group-support'),
      title: context.tr('profile.group.support'),
      icon: Icons.volunteer_activism_outlined,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _divided(context, [
          Padding(
            padding: const EdgeInsets.all(AppDimens.padding),
            // One announcement for the whole summary while it loads.
            child: Semantics(
              label: status == _SummaryStatus.loading
                  ? context.tr('profile.summary.loading')
                  : null,
              liveRegion: status == _SummaryStatus.loading,
              child: ExcludeSemantics(
                excluding: status == _SummaryStatus.loading,
                child: _Stat(
                  key: ValueKey(
                    status == _SummaryStatus.loading
                        ? 'profile-summary-loading'
                        : 'profile-summary-support',
                  ),
                  label: context.tr('profile.summary.support'),
                  value: amount == null
                      ? null
                      : Formatters.currency(amount, lang),
                  status: status,
                ),
              ),
            ),
          ),
          const _ShortcutTile(
            item: _ShortcutItem(
              id: 'profile-support-impact',
              icon: Icons.insights_outlined,
              labelKey: 'profile.support.viewImpact',
              route: Routes.impact,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Aksi lingkungan — report and action counts above the pages they lead to.
/// Guests see the same rows without the counts.
class _ActionGroup extends StatelessWidget {
  const _ActionGroup({
    required this.signedIn,
    required this.status,
    required this.summary,
  });

  final bool signedIn;
  final _SummaryStatus status;
  final ImpactSummary? summary;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    String? count(int? n) => n == null ? null : Formatters.number(n, lang);

    return SettingsGroup(
      key: const ValueKey('profile-group-actions'),
      title: context.tr('profile.group.actions'),
      icon: Icons.groups_2_outlined,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _divided(context, [
          if (signedIn)
            Padding(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Stat(
                      key: const ValueKey('profile-summary-reports'),
                      label: context.tr('profile.summary.reports'),
                      value: count(summary?.reports),
                      status: status,
                    ),
                  ),
                  const SizedBox(width: AppDimens.spacingLG),
                  Expanded(
                    child: _Stat(
                      key: const ValueKey('profile-summary-actions'),
                      label: context.tr('profile.summary.actions'),
                      value: count(summary?.actions),
                      status: status,
                    ),
                  ),
                ],
              ),
            ),
          for (final item in _actionItems) _ShortcutTile(item: item),
          const _ShortcutPair(
            first: _actionsJoinedItem,
            second: _communitiesItem,
          ),
        ]),
      ),
    );
  }
}

/// Lainnya — pages reachable from Profil that are not contributions, with
/// Pengaturan as the last row.
class _OtherGroup extends StatelessWidget {
  const _OtherGroup();

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      key: const ValueKey('profile-group-other'),
      title: context.tr('profile.group.other'),
      icon: Icons.more_horiz,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _divided(context, [
          for (final item in _otherItems) _ShortcutTile(item: item),
        ]),
      ),
    );
  }
}

/// One navigation row inside a group card.
class _ShortcutItem {
  const _ShortcutItem({
    required this.id,
    required this.icon,
    required this.labelKey,
    required this.route,
    this.captionKey,
    this.accent,
  });

  /// Stable widget key (`profile-shortcut-*`) used by tests.
  final String id;
  final IconData icon;
  final String labelKey;
  final String route;

  /// One-line description, shown by the paired tiles only.
  final String? captionKey;

  /// Icon hue for a paired tile; null uses the theme primary.
  final Color? accent;
}

/// Reporting rows: see what was sent, then send a new one.
const _actionItems = <_ShortcutItem>[
  _ShortcutItem(
    id: 'profile-shortcut-reports',
    icon: Icons.description_outlined,
    labelKey: 'profile.shortcut.reports',
    route: Routes.myReports,
  ),
  _ShortcutItem(
    id: 'profile-shortcut-report',
    icon: Icons.add_a_photo_outlined,
    labelKey: 'report_title',
    route: Routes.report,
  ),
];

/// Taking part: the actions the user joined, beside the communities that run
/// them on the coast.
const _actionsJoinedItem = _ShortcutItem(
  id: 'profile-shortcut-actions',
  icon: Icons.event_available_outlined,
  labelKey: 'profile.shortcut.actions',
  captionKey: 'profile.shortcut.actions.caption',
  route: Routes.actionAgenda,
);

const _communitiesItem = _ShortcutItem(
  id: 'profile-shortcut-communities',
  icon: Icons.diversity_3_outlined,
  labelKey: 'community_title',
  captionKey: 'profile.shortcut.communities.caption',
  route: Routes.communities,
  accent: AppColors.tealDeep,
);

const _otherItems = <_ShortcutItem>[
  _ShortcutItem(
    id: 'profile-shortcut-transparency',
    icon: Icons.account_balance_outlined,
    labelKey: 'profile.shortcut.transparency',
    route: Routes.transparency,
  ),
  _ShortcutItem(
    id: 'profile-shortcut-notifications',
    icon: Icons.notifications_outlined,
    labelKey: 'profile.shortcut.notifications',
    route: Routes.notifications,
  ),
  _ShortcutItem(
    id: 'profile-shortcut-learn',
    icon: Icons.menu_book_outlined,
    labelKey: 'profile.shortcut.learn',
    route: Routes.learn,
  ),
  // Settings content never renders inside Profil; this row pushes /settings,
  // which slides in from the bottom and leaves the tab underneath untouched.
  _ShortcutItem(
    id: 'profile-settings-menu',
    icon: Icons.settings_outlined,
    labelKey: 'settings.title',
    route: Routes.settings,
  ),
];

/// Tab destinations reachable from Profil rows.
const _shellBranches = {Routes.actionAgenda, Routes.impact};

/// Opens one row.
///
/// Most destinations are registered with the root navigator key, so they push
/// above the shell: the Profil tab stays underneath and the page gets a back
/// button. Agenda Aksi and Dampakku are branches of the [StatefulShellRoute]
/// itself; pushing one would stack a second shell (wrong tab highlighted, a
/// back arrow on a tab page), so the tab is switched with `go` instead and
/// Profil keeps its scroll position.
void _openShortcut(BuildContext context, String route) {
  if (_shellBranches.contains(route)) {
    context.go(route);
    return;
  }
  context.push(route);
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
      contentPadding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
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

/// Two destinations side by side in one row of a group card: Agenda Aksi
/// (the actions the user joined) and Komunitas Pesisir. A hairline splits the
/// halves exactly as hairlines split the rows above, so the pair reads as
/// part of the same card rather than a new component. Each half is one large
/// tap target with an icon tile, a label, a one-line caption and a chevron.
///
/// When half the width is too tight (narrow phone or large text), the tiles
/// stack into two full-width rows instead of squeezing their labels.
class _ShortcutPair extends StatelessWidget {
  const _ShortcutPair({required this.first, required this.second});

  final _ShortcutItem first;
  final _ShortcutItem second;

  @override
  Widget build(BuildContext context) {
    final divider = Theme.of(context).colorScheme.outlineVariant;

    return LayoutBuilder(
      key: const ValueKey('profile-shortcut-pair'),
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final stacked = scale > 1.3 || constraints.maxWidth < 300;

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PairTile(item: first, stacked: true),
              Divider(height: 1, thickness: 1, color: divider),
              _PairTile(item: second, stacked: true),
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _PairTile(item: first)),
              VerticalDivider(width: 1, thickness: 1, color: divider),
              Expanded(child: _PairTile(item: second)),
            ],
          ),
        );
      },
    );
  }
}

class _PairTile extends StatelessWidget {
  const _PairTile({required this.item, this.stacked = false});

  final _ShortcutItem item;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = item.accent ?? scheme.primary;
    final captionKey = item.captionKey;

    final iconTile = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(item.icon, size: 22, color: accent),
    );
    final chevron = Icon(Icons.chevron_right, color: scheme.onSurfaceVariant);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr(item.labelKey),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (captionKey != null) ...[
          const SizedBox(height: 2),
          Text(
            context.tr(captionKey),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey(item.id),
          onTap: () => _openShortcut(context, item.route),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: stacked
                  ? const EdgeInsets.symmetric(
                      horizontal: AppDimens.padding,
                      vertical: AppDimens.spacingMD,
                    )
                  : const EdgeInsets.all(AppDimens.padding),
              child: stacked
                  // Stacked, the tile becomes a plain row: a bare 24dp icon
                  // and the same 16dp gap as ListTile, so icons and labels
                  // line up with Laporan Saya and Lapor Temuan above.
                  ? Row(
                      children: [
                        Icon(item.icon, color: accent),
                        const SizedBox(width: AppDimens.spacingLG),
                        Expanded(child: texts),
                        const SizedBox(width: AppDimens.spacingSM),
                        chevron,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [iconTile, const Spacer(), chevron]),
                        const SizedBox(height: AppDimens.spacingMD),
                        texts,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
