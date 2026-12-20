import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/project_card.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../../../shared/widgets/verified_badge.dart';
import '../../../explore/domain/project.dart';
import '../../../organization/domain/organization.dart';
import '../../application/community_providers.dart';
import '../../domain/community.dart';
import '../../domain/community_links.dart';
import 'community_section_heading.dart';

/// The support chapter at the end of a community profile (step 3).
///
/// After the story has said what the community needs, the chapter answers
/// the next three questions in order: who accompanies them (the partner
/// organization), which BlueTrack projects carry that work (up to three), and
/// how to help (one primary action). It sits on its own tinted panel so the
/// switch from reading to acting is visible, and everything in it comes from
/// existing organization and project data; nothing is shown when a link is
/// missing.
///
/// Navigation is delegated: the sheet decides how to open the organization
/// profile and the donation flow, so it can guard against double taps and
/// close itself before the donation starts. Project cards open the existing
/// project detail on their own.
class CommunitySupportChapter extends ConsumerWidget {
  const CommunitySupportChapter({
    super.key,
    required this.community,
    required this.onOpenOrganization,
    required this.onSupport,
  });

  final Community community;
  final ValueChanged<Organization> onOpenOrganization;
  final ValueChanged<Project> onSupport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!community.hasLinks) return const SizedBox.shrink();
    final links = ref.watch(communityLinksProvider(community));

    final Widget? content = switch (links) {
      AsyncData(:final value) when value.isEmpty => null,
      AsyncData(:final value) => _LinkedContent(
        links: value,
        onOpenOrganization: onOpenOrganization,
        onSupport: onSupport,
      ),
      AsyncError() => _LinksError(
        onRetry: () => ref.invalidate(communityLinksProvider(community)),
      ),
      _ => const _LinksLoading(),
    };
    if (content == null) return const SizedBox.shrink();

    return Container(
      key: const ValueKey('community-support-chapter'),
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.all(AppDimens.padding),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: context.colorScheme.outlineVariant),
      ),
      child: AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: content,
      ),
    );
  }
}

class _LinkedContent extends StatelessWidget {
  const _LinkedContent({
    required this.links,
    required this.onOpenOrganization,
    required this.onSupport,
  });

  final CommunityLinks links;
  final ValueChanged<Organization> onOpenOrganization;
  final ValueChanged<Project> onSupport;

  @override
  Widget build(BuildContext context) {
    final organization = links.organization;
    final target = links.supportTarget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (organization != null) ...[
          CommunitySectionHeading(
            icon: Icons.handshake_outlined,
            title: context.tr('community_detail_org_title'),
          ),
          const SizedBox(height: AppDimens.spacingMD),
          _OrganizationTile(
            organization: organization,
            onTap: () => onOpenOrganization(organization),
          ),
        ],
        if (links.projects.isNotEmpty) ...[
          if (organization != null) const SizedBox(height: 28),
          CommunitySectionHeading(
            icon: Icons.layers_outlined,
            title: context.tr('community_detail_projects_title'),
            subtitle: context.tr('community_detail_projects_body'),
          ),
          const SizedBox(height: AppDimens.spacingMD),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = _fitsCompactCard(context, constraints.maxWidth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final project in links.projects)
                    Padding(
                      key: ValueKey('community-related-project-${project.id}'),
                      padding: const EdgeInsets.only(
                        bottom: AppDimens.spacingSM,
                      ),
                      child: _TapLock(
                        child: ProjectCard(project: project, compact: compact),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        if (target != null) ...[
          const SizedBox(height: 20),
          _SupportPanel(target: target, onSupport: () => onSupport(target)),
        ],
      ],
    );
  }
}

/// Whether the compact project row fits at the current font and text scale.
///
/// The compact row's text column is the card width minus the 96dp cover and
/// paddings (134dp). Its widest fixed item is the funding line of a fully
/// funded project: the "Tercapai" chip (labelSmall bold, 6dp side padding)
/// after an 8dp gap, beside a progress bar kept at least 24dp wide. That chip
/// is measured with the real font, so the compact row stays in use whenever
/// it fits (also at 200% on a 360dp phone) and the full card, the same
/// project card stacked, only takes over where it would not.
bool _fitsCompactCard(BuildContext context, double width) {
  final style = Theme.of(context).textTheme.labelSmall
      ?.copyWith(fontWeight: FontWeight.w700);
  final chip = TextPainter(
    text: TextSpan(text: context.tr('p03_reached'), style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final needed = chip.width + 12 + 8 + 24;
  chip.dispose();
  return width - 134 >= needed;
}

/// The partner organization as one tappable row. The whole row is the
/// target (≥ 48dp), and the visible "Lihat profil organisasi" link tells the
/// user where the tap goes before they make it.
class _OrganizationTile extends StatelessWidget {
  const _OrganizationTile({required this.organization, required this.onTap});

  final Organization organization;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _hexColor(organization.color) ?? scheme.primary;
    final isCommunity = organization.type == OrganizationType.community;
    final meta = [
      organization.location,
      context.tr('org.established', {
        'year': organization.establishedYear.toString(),
      }),
    ].join(' · ');
    final verified = organization.verified
        ? ' ${context.tr('org.verified')}.'
        : '';

    return Semantics(
      button: true,
      label:
          context.tr('community_detail_org_semantics', {
            'name': organization.name,
            'meta': meta,
          }) +
          verified,
      hint: context.tr('community_detail_org_open'),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        key: ValueKey('community-org-${organization.id}'),
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.spacingMD),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(
                    isCommunity ? Icons.groups : Icons.business,
                    color: color,
                  ),
                ),
                const SizedBox(width: AppDimens.spacingMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: organization.name,
                          children: [
                            if (organization.verified)
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  // Display only: the row has one target.
                                  child: IgnorePointer(
                                    child: VerifiedBadge(compact: true),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppDimens.spacingXS),
                      Text(
                        context.tr('community_detail_org_open'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDimens.spacingSM),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One primary action. Order matters: the panel first names the project the
/// button will open, then states where the money goes (Fund A) right above
/// the button, then says what happens after the tap, so nothing about the
/// action is a surprise.
class _SupportPanel extends StatelessWidget {
  const _SupportPanel({required this.target, required this.onSupport});

  final Project target;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      key: const ValueKey('community-support-panel'),
      padding: const EdgeInsets.all(AppDimens.padding),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommunitySectionHeading(
            icon: Icons.favorite_outline,
            title: context.tr('community_detail_support_title'),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            context.tr('community_detail_support_target'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Row(
            key: const ValueKey('community-support-target'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryIcon(category: target.category, size: 24),
              const SizedBox(width: AppDimens.spacingSM),
              Expanded(
                child: Text(
                  target.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.spacingLG),
          Container(
            key: const ValueKey('community-support-fund-a'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.spacingMD,
              vertical: AppDimens.spacingSM,
            ),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.verified_outlined,
                    size: 18,
                    color: AppColors.successDeep,
                  ),
                ),
                const SizedBox(width: AppDimens.spacingSM),
                Expanded(
                  child: Text(
                    context.tr('community_support_fund_a'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.successDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          // Deep coral keeps the app's donate colour while clearing 4.5:1
          // for the white label. Screen readers hear the target project too.
          FilledButton.icon(
            key: const ValueKey('community-support-cta'),
            onPressed: onSupport,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: AppColors.coralDeep,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.volunteer_activism),
            label: Text(
              context.tr('community_support_cta'),
              semanticsLabel: context.tr('community_support_cta_semantics', {
                'project': target.title,
              }),
            ),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            context.tr('community_support_reassure'),
            key: const ValueKey('community-support-reassure'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LinksLoading extends StatelessWidget {
  const _LinksLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const ValueKey('community-links-loading'),
      label: context.tr('community_links_loading'),
      child: const ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(width: 160, height: 18),
            SizedBox(height: AppDimens.spacingMD),
            Skeleton(height: 72, radius: AppDimens.cardRadius),
            SizedBox(height: 28),
            Skeleton(width: 140, height: 18),
            SizedBox(height: AppDimens.spacingMD),
            Skeleton(height: 120, radius: AppDimens.cardRadius),
          ],
        ),
      ),
    );
  }
}

class _LinksError extends StatelessWidget {
  const _LinksError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      key: const ValueKey('community-links-error'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: scheme.error),
            const SizedBox(width: AppDimens.spacingSM),
            Expanded(
              child: Text(
                context.tr('community_links_error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.spacingSM),
        OutlinedButton.icon(
          key: const ValueKey('community-links-retry'),
          onPressed: onRetry,
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: const Icon(Icons.refresh, size: 20),
          label: Text(context.tr('common.retry')),
        ),
      ],
    );
  }
}

/// Lets one tap through, then ignores taps for a short moment so a quick
/// double tap on a card cannot push the project detail twice. Drags (the
/// sheet scrolling under a finger) never lock.
class _TapLock extends StatefulWidget {
  const _TapLock({required this.child});

  final Widget child;

  @override
  State<_TapLock> createState() => _TapLockState();
}

class _TapLockState extends State<_TapLock> {
  static const _lockFor = Duration(milliseconds: 800);

  Offset? _down;
  bool _locked = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onUp(PointerUpEvent event) {
    final down = _down;
    _down = null;
    if (down == null || (event.position - down).distance > kTouchSlop) return;
    // IgnorePointer only applies from the next frame, so the tap that is
    // ending still lands; the ones after it do not.
    setState(() => _locked = true);
    _timer?.cancel();
    _timer = Timer(_lockFor, () {
      if (mounted) setState(() => _locked = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _down = event.position,
      onPointerCancel: (_) => _down = null,
      onPointerUp: _onUp,
      child: IgnorePointer(ignoring: _locked, child: widget.child),
    );
  }
}

Color? _hexColor(String hex) {
  final digits = hex.replaceFirst('#', '');
  if (digits.length != 6) return null;
  final value = int.tryParse('FF$digits', radix: 16);
  return value == null ? null : Color(value);
}
