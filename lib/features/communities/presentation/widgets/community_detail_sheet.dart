import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/state/app_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/coral_icon.dart';
import '../../../explore/domain/project.dart';
import '../../../organization/domain/organization.dart';
import '../../domain/community.dart';
import 'community_card.dart';
import 'community_section_heading.dart';
import 'community_support_chapter.dart';

/// What the reader chose before the sheet closed: support for one related
/// project. The page opens the donation flow after the sheet is gone, so
/// backing out of that flow lands on the list, not on a stale sheet.
class CommunitySupportRequest {
  const CommunitySupportRequest(this.projectId);

  final String projectId;
}

/// Opens the Komunitas Pesisir detail as a modal bottom sheet.
///
/// The sheet starts at 90% of the available height and can be pulled up to
/// full height for reading, or down to close. It is a modal on the page's own
/// navigator, so the list underneath keeps its search text, focus filter and
/// scroll offset, and the system back button closes the sheet first. No route
/// is added. The [Community] that was tapped is passed in, so the story needs
/// no network and works offline; the partner and related projects come from
/// the bundled organization and project data.
///
/// Completes with a [CommunitySupportRequest] when the reader pressed the
/// support button, or null when the sheet was simply closed.
Future<CommunitySupportRequest?> showCommunityDetailSheet(
  BuildContext context, {
  required Community community,
}) {
  return showModalBottomSheet<CommunitySupportRequest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDimens.cardRadius),
      ),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      // Pulling below 40% closes the sheet; releasing in between snaps back.
      minChildSize: 0.4,
      maxChildSize: 1,
      snap: true,
      snapSizes: const [0.9],
      builder: (context, controller) =>
          CommunityDetailSheet(community: community, controller: controller),
    ),
  );
}

/// Glyphs for program and support-need ids from the mock.
abstract final class CommunityDetailIcons {
  static IconData program(String key) => switch (key) {
    'patrol' => Icons.shield_outlined,
    'logbook' => Icons.menu_book_outlined,
    'cold' => Icons.ac_unit,
    'nursery' => Icons.yard_outlined,
    'mangrove' => Icons.forest_outlined,
    'recycle' => Icons.recycling,
    'seaweed' => Icons.grass,
    'market' => Icons.storefront_outlined,
    'guide' => Icons.tour_outlined,
    'boat' => Icons.anchor,
    'barrier' => Icons.fence,
    'safety' => Icons.support,
    'savings' => Icons.savings_outlined,
    'fish' => Icons.set_meal_outlined,
    _ => Icons.eco_outlined,
  };

  static IconData need(CommunitySupportNeed need) => switch (need) {
    CommunitySupportNeed.relawan => Icons.volunteer_activism_outlined,
    CommunitySupportNeed.peralatan => Icons.handyman_outlined,
    CommunitySupportNeed.pelatihan => Icons.school_outlined,
    CommunitySupportNeed.bibit => Icons.eco_outlined,
    CommunitySupportNeed.aksesPasar => Icons.storefront_outlined,
    CommunitySupportNeed.pendanaan => Icons.savings_outlined,
    CommunitySupportNeed.promosi => Icons.campaign_outlined,
    CommunitySupportNeed.kajian => Icons.science_outlined,
  };
}

/// The sheet body. Public so tests can find it by type.
///
/// Reading order answers the user's questions in turn: who they are (hero,
/// facts) → what they do → why it matters (with one illustrative voice) →
/// which programs run and what each one changes → what support they need →
/// who accompanies them, which projects carry the work and how to help →
/// a clear end with the way back. The fixed top bar keeps the close button
/// in reach and shows the community name once the hero scrolls away, so the
/// reader never loses track of whose profile this is.
class CommunityDetailSheet extends StatefulWidget {
  const CommunityDetailSheet({
    super.key,
    required this.community,
    required this.controller,
  });

  final Community community;
  final ScrollController controller;

  @override
  State<CommunityDetailSheet> createState() => _CommunityDetailSheetState();
}

class _CommunityDetailSheetState extends State<CommunityDetailSheet>
    with SingleTickerProviderStateMixin {
  /// Scroll offset after which the name moves into the top bar.
  static const _condenseAt = 120.0;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  bool _condensed = false;

  /// Set while a route opened from the sheet is in flight, so a double tap
  /// cannot push the same page twice or pop the sheet twice.
  bool _navigating = false;

  final _chapterKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (!_entrance.isAnimating && _entrance.value == 0) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    _entrance.dispose();
    super.dispose();
  }

  void _onScroll() {
    final controller = widget.controller;
    if (!controller.hasClients) return;
    final condensed = controller.offset > _condenseAt;
    if (condensed != _condensed) setState(() => _condensed = condensed);
  }

  void _close() {
    if (_navigating) return;
    Navigator.of(context).maybePop();
  }

  /// The organization profile opens above the sheet; back returns here with
  /// the reading position intact.
  Future<void> _openOrganization(Organization organization) async {
    if (_navigating) return;
    _navigating = true;
    try {
      await context.push(Routes.orgDetailUrl(organization.id));
    } finally {
      _navigating = false;
    }
  }

  /// Closes the sheet and lets the page open the donation flow.
  void _support(Project project) {
    if (_navigating) return;
    _navigating = true;
    Navigator.of(context).pop(CommunitySupportRequest(project.id));
  }

  void _jumpToChapter() {
    final target = _chapterKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final community = widget.community;
    final profile = community.profile;
    final lang = Localizations.localeOf(context).languageCode;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    // Each block fades and rises in turn on open; everything after the
    // fourth block shares the last step so a long profile never waits.
    var step = 0;
    Widget reveal(Widget child) =>
        _Reveal(animation: _entrance, index: math.min(step++, 4), child: child);

    final sections = <Widget>[
      reveal(
        _Hero(
          community: community,
          onJump: community.hasLinks ? _jumpToChapter : null,
        ),
      ),
      if (profile == null)
        reveal(
          Padding(
            padding: const EdgeInsets.only(top: AppDimens.spacingXL),
            child: Text(
              context.tr('community_detail_missing'),
              key: const ValueKey('community-detail-missing'),
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
        )
      else ...[
        if (profile.summary != null || profile.activities.isNotEmpty)
          reveal(_AboutSection(profile: profile, lang: lang)),
        if (profile.whyItMatters != null || profile.story != null)
          reveal(
            _WhySection(profile: profile, focus: community.focus, lang: lang),
          ),
        if (profile.programs.isNotEmpty)
          reveal(
            _ProgramsSection(
              programs: profile.programs,
              focus: community.focus,
              lang: lang,
            ),
          ),
        if (profile.needs.isNotEmpty)
          reveal(_NeedsSection(needs: profile.needs)),
      ],
      reveal(
        CommunitySupportChapter(
          key: _chapterKey,
          community: community,
          onOpenOrganization: _openOrganization,
          onSupport: _support,
        ),
      ),
      reveal(_Closure(name: community.name, onBack: _close)),
    ];

    return Semantics(
      key: ValueKey('community-detail-${community.id}'),
      container: true,
      explicitChildNodes: true,
      label: context.tr('community_detail_semantics', {'name': community.name}),
      child: Column(
        children: [
          _TopBar(name: community.name, condensed: _condensed, onClose: _close),
          const _OfflineNote(),
          Expanded(
            // One bounded profile, built in full: the hero's jump link can
            // then reach the support chapter at the end (a lazy list would
            // not have built it yet), and scrolling only repaints.
            child: SingleChildScrollView(
              key: const ValueKey('community-detail-scroll'),
              controller: widget.controller,
              padding: EdgeInsets.fromLTRB(
                AppDimens.padding,
                AppDimens.spacingSM,
                AppDimens.padding,
                AppDimens.spacingXL + bottomInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sections,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Staggered fade + short rise for one block of the sheet.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = index * 0.12;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, math.min(start + 0.5, 1), curve: Curves.easeOut),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Fixed bar under the drag handle: what this is (eyebrow, then the name once
/// the hero has scrolled away) and the close button, always within reach.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.name,
    required this.condensed,
    required this.onClose,
  });

  final String name;
  final bool condensed;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            0,
            AppDimens.spacingSM,
            AppDimens.spacingXS,
          ),
          child: Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: duration,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: condensed
                      ? Text(
                          name,
                          key: const ValueKey('community-detail-bar-name'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        )
                      : Text(
                          context.tr('community_detail_eyebrow'),
                          key: const ValueKey('community-detail-bar-eyebrow'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: AppDimens.spacingSM),
              IconButton(
                key: const ValueKey('community-detail-close'),
                tooltip: context.tr('community_detail_close'),
                onPressed: onClose,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: scheme.surfaceContainerHighest,
                  foregroundColor: scheme.onSurface,
                  side: BorderSide.none,
                ),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        // The hairline appears only once content scrolls under the bar.
        AnimatedOpacity(
          duration: duration,
          opacity: condensed ? 1 : 0,
          child: Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
        ),
      ],
    );
  }
}

/// Shown only offline: the profile still reads from on-device data.
class _OfflineNote extends StatelessWidget {
  const _OfflineNote();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OfflineController.instance,
      builder: (context, _) {
        if (!OfflineController.instance.offline) {
          return const SizedBox.shrink();
        }
        final scheme = context.colorScheme;
        return Padding(
          key: const ValueKey('community-detail-offline'),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            AppDimens.spacingSM,
            AppDimens.padding,
            0,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.spacingMD,
              vertical: AppDimens.spacingSM,
            ),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.cloud_off,
                    size: 18,
                    color: AppColors.warningDeep,
                  ),
                ),
                const SizedBox(width: AppDimens.spacingSM),
                Expanded(
                  child: Text(
                    context.tr('community_detail_offline'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// --- Hero --------------------------------------------------------------------

/// Identity at a glance: focus, name, region, the community's own line, and
/// three facts. A soft tint of the focus hue with faint wave lines sets the
/// scene; every text stays in ink for contrast.
class _Hero extends StatelessWidget {
  const _Hero({required this.community, this.onJump});

  final Community community;

  /// Scrolls to the support chapter; null hides the link (no partner and no
  /// related projects in the data).
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final profile = community.profile;
    final accent = CommunityFocusStyle.color(community.focus);
    final tagline = profile?.tagline?.resolve(lang);

    return ClipRRect(
      key: const ValueKey('community-detail-hero'),
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.14),
              accent.withValues(alpha: 0.04),
            ],
          ),
        ),
        child: CustomPaint(
          painter: _ShoreWavesPainter(color: accent),
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(
                          AppDimens.cardRadius,
                        ),
                      ),
                      child: Icon(
                        CommunityFocusStyle.icon(community.focus),
                        size: 28,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: AppDimens.spacingMD),
                    Flexible(
                      child: CommunityFocusBadge(focus: community.focus),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.spacingLG),
                Semantics(
                  header: true,
                  child: Text(
                    community.name,
                    key: const ValueKey('community-detail-name'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.spacingSM),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppDimens.spacingXS),
                    Expanded(
                      child: Text(
                        community.region,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (tagline != null) ...[
                  const SizedBox(height: AppDimens.spacingLG),
                  Container(
                    padding: const EdgeInsets.only(left: AppDimens.spacingMD),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: accent, width: 3)),
                    ),
                    child: Text(
                      tagline,
                      key: const ValueKey('community-detail-tagline'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppDimens.spacingLG),
                _FactStrip(community: community, lang: lang),
                if (onJump case final onJump?) ...[
                  const SizedBox(height: AppDimens.spacingSM),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('community-detail-jump'),
                      onPressed: onJump,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: scheme.onPrimaryContainer,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.spacingSM,
                        ),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.arrow_downward, size: 18),
                      label: Text(context.tr('community_detail_jump')),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three facts on a white strip inside the hero: members, year founded and
/// running programs. Side by side normally; stacked as label rows when the
/// columns would get too narrow (small phone or large text).
class _FactStrip extends StatelessWidget {
  const _FactStrip({required this.community, required this.lang});

  final Community community;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final profile = community.profile;
    final facts = <(String, String)>[
      (
        Formatters.number(community.members, lang),
        context.tr(
          community.members == 1
              ? 'community_member_unit_one'
              : 'community_member_unit',
        ),
      ),
      if (profile?.foundedYear case final year?)
        ('$year', context.tr('community_detail_fact_founded')),
      if (profile != null && profile.programs.isNotEmpty)
        (
          '${profile.programs.length}',
          context.tr('community_detail_fact_programs'),
        ),
    ];

    return Container(
      key: const ValueKey('community-detail-facts'),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final stacked =
              constraints.maxWidth / facts.length < 92 * scale || scale > 1.5;

          if (stacked) {
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.spacingMD,
                vertical: AppDimens.spacingSM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final fact in facts)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimens.spacingXS,
                      ),
                      child: _Fact(
                        value: fact.$1,
                        label: fact.$2,
                        inline: true,
                      ),
                    ),
                ],
              ),
            );
          }

          return IntrinsicHeight(
            child: Row(
              children: [
                for (var i = 0; i < facts.length; i++) ...[
                  if (i > 0)
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: AppDimens.spacingMD,
                      endIndent: AppDimens.spacingMD,
                      color: scheme.outlineVariant,
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.spacingMD,
                        vertical: AppDimens.spacingMD,
                      ),
                      child: _Fact(value: facts[i].$1, label: facts[i].$2),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.value, required this.label, this.inline = false});

  final String value;
  final String label;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final valueStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      label: '$value $label',
      child: ExcludeSemantics(
        child: inline
            ? Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: value, style: valueStyle),
                    TextSpan(text: '  $label', style: labelStyle),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, maxLines: 1, style: valueStyle),
                  const SizedBox(height: 2),
                  Text(label, style: labelStyle),
                ],
              ),
      ),
    );
  }
}

/// Faint horizon lines along the bottom-right of the hero.
class _ShoreWavesPainter extends CustomPainter {
  const _ShoreWavesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final startX = size.width * 0.45;
    for (var layer = 0; layer < 3; layer++) {
      paint.color = color.withValues(alpha: 0.10 + layer * 0.03);
      final baseline = 36.0 + layer * 14;
      final path = Path()..moveTo(startX, baseline);
      for (var x = startX; x <= size.width; x += 4) {
        final t = (x - startX) / 46;
        path.lineTo(x, baseline + math.sin(t * math.pi + layer) * 4);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ShoreWavesPainter oldDelegate) =>
      oldDelegate.color != color;
}

// --- Sections ----------------------------------------------------------------

/// Space above every section after the hero: whitespace, not boxes, groups
/// the story.
const _sectionGap = 32.0;

/// "Siapa mereka" (summary) and "Yang mereka kerjakan" (activities as a short
/// connected sequence, like a day on the coast).
class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.profile, required this.lang});

  final CommunityProfile profile;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = profile.summary?.resolve(lang);

    return Padding(
      key: const ValueKey('community-detail-about'),
      padding: const EdgeInsets.only(top: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summary != null) ...[
            CommunitySectionHeading(
              icon: Icons.groups_outlined,
              title: context.tr('community_detail_about_title'),
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Text(
              summary,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurface,
                height: 1.55,
              ),
            ),
          ],
          if (profile.activities.isNotEmpty) ...[
            if (summary != null) const SizedBox(height: _sectionGap),
            CommunitySectionHeading(
              icon: Icons.waves,
              title: context.tr('community_detail_activities_title'),
            ),
            const SizedBox(height: AppDimens.spacingMD),
            for (var i = 0; i < profile.activities.length; i++)
              _ActivityStep(
                index: i + 1,
                text: profile.activities[i].resolve(lang),
                isLast: i == profile.activities.length - 1,
              ),
          ],
        ],
      ),
    );
  }
}

/// One numbered activity joined to the next by a thin line.
class _ActivityStep extends StatelessWidget {
  const _ActivityStep({
    required this.index,
    required this.text,
    required this.isLast,
  });

  final int index;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$index',
                    textScaler: TextScaler.noScaling,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppDimens.spacingMD),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 3,
                bottom: isLast ? 0 : AppDimens.spacingLG,
              ),
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mengapa ini penting": the one tinted callout in the sheet, because it is
/// the point of the whole profile, followed by the illustrative voice that
/// makes it human. The voice carries its disclaimer before the quote, so it
/// is never read as a real testimonial.
class _WhySection extends StatelessWidget {
  const _WhySection({
    required this.profile,
    required this.focus,
    required this.lang,
  });

  final CommunityProfile profile;
  final CommunityFocus focus;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = CommunityFocusStyle.color(focus);
    final why = profile.whyItMatters?.resolve(lang);
    final story = profile.story;

    return Padding(
      key: const ValueKey('community-detail-why'),
      padding: const EdgeInsets.only(top: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (why != null) ...[
            CommunitySectionHeading(
              icon: Icons.lightbulb_outline,
              title: context.tr('community_detail_why_title'),
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Container(
              padding: const EdgeInsets.all(AppDimens.padding),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppDimens.cardRadius),
              ),
              child: Text(
                why,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ),
          ],
          if (story != null) ...[
            if (why != null) const SizedBox(height: AppDimens.spacingXL),
            _StoryQuote(story: story, accent: accent, lang: lang),
          ],
        ],
      ),
    );
  }
}

class _StoryQuote extends StatelessWidget {
  const _StoryQuote({
    required this.story,
    required this.accent,
    required this.lang,
  });

  final CommunityStory story;
  final Color accent;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quote = story.quote.resolve(lang);
    final speaker = story.speaker.resolve(lang);
    final disclaimer = context.tr('community_detail_story_disclaimer');

    return Semantics(
      key: const ValueKey('community-detail-story'),
      container: true,
      label:
          '${context.tr('community_detail_story_title')}. $disclaimer. '
          '“$quote” — $speaker',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppDimens.spacingSM,
              runSpacing: AppDimens.spacingXS,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  context.tr('community_detail_story_title'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                // Same outlined marker as the list's "Data contoh" badge.
                Container(
                  key: const ValueKey('community-detail-story-disclaimer'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppDimens.spacingXS),
                      Flexible(
                        child: Text(
                          disclaimer,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.spacingMD),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.format_quote_rounded, size: 32, color: accent),
                const SizedBox(width: AppDimens.spacingSM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          quote,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppDimens.spacingSM),
                      Text(
                        '— $speaker',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Running programs as a ruled list: each program's glyph and name, then its
/// benefit set off underneath so cause and effect read as one pair.
class _ProgramsSection extends StatelessWidget {
  const _ProgramsSection({
    required this.programs,
    required this.focus,
    required this.lang,
  });

  final List<CommunityProgram> programs;
  final CommunityFocus focus;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      key: const ValueKey('community-detail-programs'),
      padding: const EdgeInsets.only(top: _sectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommunitySectionHeading(
            icon: Icons.event_repeat_outlined,
            title: context.tr('community_detail_programs_title'),
          ),
          const SizedBox(height: AppDimens.spacingSM),
          for (var i = 0; i < programs.length; i++) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
            _ProgramRow(
              program: programs[i],
              index: i + 1,
              count: programs.length,
              accent: CommunityFocusStyle.color(focus),
              lang: lang,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgramRow extends StatelessWidget {
  const _ProgramRow({
    required this.program,
    required this.index,
    required this.count,
    required this.accent,
    required this.lang,
  });

  final CommunityProgram program;
  final int index;
  final int count;
  final Color accent;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = program.name.resolve(lang);
    final benefit = program.benefit.resolve(lang);

    return Semantics(
      key: ValueKey('community-detail-program-$index'),
      container: true,
      label: context.tr('community_detail_program_semantics', {
        'index': '$index',
        'count': '$count',
        'name': name,
        'benefit': benefit,
      }),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimens.spacingLG),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: program.iconKey == 'coral'
                    ? CoralIcon(size: 22, color: accent)
                    : Icon(
                        CommunityDetailIcons.program(program.iconKey),
                        size: 22,
                        color: accent,
                      ),
              ),
              const SizedBox(width: AppDimens.spacingMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppDimens.spacingSM),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.subdirectory_arrow_right,
                            size: 16,
                            color: AppColors.successDeep,
                          ),
                        ),
                        const SizedBox(width: AppDimens.spacingXS),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${context.tr('community_detail_benefit_label')}: ',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.successDeep,
                                  ),
                                ),
                                TextSpan(
                                  text: benefit,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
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

/// Support needs as read-only chips: they describe the community, and the
/// way to act on them is the support chapter below, so nothing here is
/// tappable (a chip that does nothing would invite a wrong tap).
class _NeedsSection extends StatelessWidget {
  const _NeedsSection({required this.needs});

  final List<CommunitySupportNeed> needs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      key: const ValueKey('community-detail-needs'),
      padding: const EdgeInsets.only(top: _sectionGap - AppDimens.spacingLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
          const SizedBox(height: _sectionGap),
          CommunitySectionHeading(
            icon: Icons.inventory_2_outlined,
            title: context.tr('community_detail_needs_title'),
            subtitle: context.tr('community_detail_needs_body'),
          ),
          const SizedBox(height: AppDimens.spacingMD),
          Wrap(
            spacing: AppDimens.spacingSM,
            runSpacing: AppDimens.spacingSM,
            children: [
              for (final need in needs)
                Chip(
                  key: ValueKey('community-detail-need-${need.id}'),
                  avatar: Icon(
                    CommunityDetailIcons.need(need),
                    size: 18,
                    color: scheme.primary,
                  ),
                  label: Text(context.tr(need.labelKey)),
                  labelStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                  backgroundColor: scheme.surface,
                  side: BorderSide(color: scheme.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.cardRadius),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The end of the story: says the profile is complete and offers the one way
/// back, so the reader never has to hunt for it.
class _Closure extends StatelessWidget {
  const _Closure({required this.name, required this.onBack});

  final String name;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.waves, color: scheme.outline, size: 24),
          const SizedBox(height: AppDimens.spacingSM),
          Text(
            context.tr('community_detail_end', {'name': name}),
            key: const ValueKey('community-detail-end'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDimens.spacingLG),
          OutlinedButton.icon(
            key: const ValueKey('community-detail-back'),
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: scheme.onPrimaryContainer,
              side: BorderSide(color: scheme.outlineVariant),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimens.cardRadius),
              ),
            ),
            icon: const Icon(Icons.arrow_back, size: 20),
            label: Text(context.tr('community_detail_back')),
          ),
        ],
      ),
    );
  }
}
