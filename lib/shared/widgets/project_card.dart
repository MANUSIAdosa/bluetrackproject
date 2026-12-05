import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../features/explore/data/saved_project_store.dart';
import '../../features/explore/domain/project.dart';
import 'category_icon.dart';
import 'progress_bar.dart';
import 'verified_badge.dart';
import 'wave_placeholder.dart';

/// Project card used by Explore (vertical list + "for you" rail) and Org
/// Profile.
///
/// The vertical list lets the card size to its content, so a one-line title
/// does not leave a reserved gap. The rail ([rail]) needs every card to be the
/// same height: it sits in a fixed-height row and pins the funding block to the
/// bottom, with the leftover space absorbed between the text and funding
/// blocks. All line heights are explicit so [heightFor] can give the rail the
/// exact cross-axis extent a horizontal `ListView` needs.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    this.onSavedChanged,
    this.rail = false,
    this.compact = false,
  });

  static const double _gap4 = 4;
  static const double _gap8 = 8;
  static const double _gap12 = 12;
  static const double _padding = 16;
  static const double _donateHeight = 48;
  static const double _progressHeight = 8;

  static const double _titleSize = 16;
  static const double _titleHeight = 1.3;
  static const double _orgSize = 14;
  static const double _orgHeight = 1.3;
  static const double _locationHeight = 1.2;
  static const double _percentSize = 12;
  static const double _percentHeight = 1.2;
  static const double _amountSize = 22;
  static const double _amountHeight = 1.2;
  static const double _targetSize = 12;
  static const double _targetHeight = 1.2;
  static const double _iconSize = 14;
  static const double _badgeSize = 20;

  final Project project;
  final VoidCallback? onSavedChanged;

  /// Rail mode: fixed height from [heightFor], bottom block pinned to the
  /// card's bottom edge. False lets the card follow its content.
  final bool rail;

  /// Compact row mode for the list beneath the interest deck. Keeps the same
  /// card identity while letting the first row share the phone's first screen.
  final bool compact;

  static double _line(double size, double height, double scale) =>
      size * height * scale;

  static double _orgRowHeight(double scale) =>
      math.max(_line(_orgSize, _orgHeight, scale), _badgeSize);

  static double _titleAreaHeight(double scale) =>
      (_line(_titleSize, _titleHeight, scale) * 2).ceilToDouble();

  /// Exact height of a rail card at [width]. The horizontal rail cannot ask a
  /// `ListView` for an intrinsic height, so it asks the card instead.
  static double heightFor(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return width / 2.8 +
        _gap12 * 2 +
        _titleAreaHeight(scale) +
        _gap8 +
        _orgRowHeight(scale) +
        _gap4 +
        _line(_percentSize, _percentHeight, scale) +
        _gap4 +
        _progressHeight +
        _gap8 +
        _line(_amountSize, _amountHeight, scale) +
        _gap4 +
        _line(_targetSize, _targetHeight, scale) +
        2; // guard against fractional line heights
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final saved = SavedProjectsController.instance.isSaved(project.id);
    final text = _CardText.of(context);

    if (compact) {
      return Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          side: BorderSide(color: context.colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: () => context.push('/project/${project.id}'),
          child: Padding(
            padding: const EdgeInsets.all(_gap12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 96),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(_gap12),
                            child: _cover(context),
                          ),
                        ),
                        Positioned(
                          top: -4,
                          right: -4,
                          child: _SaveButton(
                            project: project,
                            saved: saved,
                            surface: false,
                            overlay: true,
                            onSavedChanged: onSavedChanged,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: _gap12),
                  Expanded(child: _compactBody(context, text)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final gallery = AspectRatio(
      aspectRatio: rail ? 2.8 : 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _cover(context),
          // 60% black at the top keeps white icons above 4.5:1 even on the
          // lightest mock gallery colour and the white wave bands.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.galleryTopScrim, Color(0x00000000)],
              ),
            ),
          ),
          Positioned(
            left: _gap12,
            top: _gap12,
            child: _CategoryBadge(category: project.category, text: text),
          ),
          Positioned(
            top: _gap8,
            right: _gap8,
            child: _SaveButton(
              project: project,
              saved: saved,
              onSavedChanged: onSavedChanged,
            ),
          ),
        ],
      ),
    );

    final body = Padding(
      padding: EdgeInsets.all(rail ? _gap12 : _padding),
      child: _body(context, lang, text),
    );

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        side: BorderSide(color: context.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => context.push('/project/${project.id}'),
        child: Column(
          mainAxisSize: rail ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            gallery,
            if (rail) Expanded(child: body) else body,
          ],
        ),
      ),
    );
  }

  /// Cover photo when the project has evidence imagery; the wave artwork stays
  /// underneath so the card never flashes blank while the image loads, and it
  /// remains the fallback if the asset is missing.
  Widget _cover(BuildContext context) {
    final asset = project.coverAsset;
    final wave = WavePlaceholder(
      colors: project.galleryColors,
      seed: project.id,
    );
    if (asset == null) return wave;
    // The compact row paints this at 96dp; decode only the pixels that size
    // needs instead of the full 800x600 asset for every row.
    final cacheWidth = compact
        ? (96 * MediaQuery.devicePixelRatioOf(context)).round()
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        wave,
        Image.asset(
          asset,
          cacheWidth: cacheWidth,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _compactBody(BuildContext context, _CardText text) {
    final lang = Localizations.localeOf(context).languageCode;
    final percent = (project.progress * 100).round();
    final price = project.raisedAmount == 0
        ? context.tr('p03_no_donation')
        : Formatters.currency(project.raisedAmount, lang);
    final priceStyle = project.raisedAmount == 0
        ? text.compactAmount?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.colorScheme.onSurfaceVariant,
          )
        : text.compactAmount;
    // Deep ocean keeps 12/700 legible on white; bright ocean is a fill colour
    // and only reaches 4.10:1 here.
    final percentStyle = text.percent?.copyWith(
      color: context.colorScheme.onPrimaryContainer,
    );
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final progressArea = 20 * scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // One measured line keeps every compact row the same height; long
        // titles end in an ellipsis instead of making one card taller.
        Text(
          project.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.compactTitle,
        ),
        const SizedBox(height: _gap4),
        Row(
          children: [
            Expanded(
              child: Text(
                project.orgName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.compactOrg,
              ),
            ),
            if (project.orgVerified) ...[
              const SizedBox(width: _gap4),
              const VerifiedBadge(compact: true, size: 14),
            ],
          ],
        ),
        const SizedBox(height: _gap8),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(price, maxLines: 1, style: priceStyle),
          ),
        ),
        const SizedBox(height: _gap8),
        SizedBox(
          height: progressArea,
          child: Row(
            children: [
              Expanded(child: ProgressBar(value: project.progress, height: 6)),
              const SizedBox(width: _gap8),
              if (percent >= 100)
                const _ReachedChip()
              else
                Text(
                  context.tr('p03_percent_compact', {'n': '$percent'}),
                  maxLines: 1,
                  style: percentStyle,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, String lang, _CardText text) {
    final percent = (project.progress * 100).round();

    return Column(
      mainAxisSize: rail ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top text block.
        Text(
          project.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.title,
        ),
        const SizedBox(height: _gap8),
        Row(
          children: [
            Expanded(
              child: Text(
                project.orgName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.org,
              ),
            ),
            if (project.orgVerified) const VerifiedBadge(compact: true),
          ],
        ),
        // The deck keeps title, organization and money; location and target
        // belong on the detail page, not in the first viewport.
        if (!rail) ...[
          const SizedBox(height: _gap4),
          Row(
            children: [
              Icon(
                Icons.place_outlined,
                size: _iconSize,
                color: context.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: _gap4),
              Expanded(
                child: Text(
                  project.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.location,
                ),
              ),
            ],
          ),
        ],
        // The rail absorbs its extra height here, between the text and the
        // funding block, so the bottom block sits on the card's bottom edge.
        if (rail) const Spacer() else const SizedBox(height: _gap12),
        // Bottom block.
        Text(
          context.tr('p03_percent_funded', {'n': '$percent'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.percent,
        ),
        const SizedBox(height: _gap4),
        SizedBox(
          width: double.infinity,
          child: ProgressBar(value: project.progress, height: _progressHeight),
        ),
        SizedBox(height: rail ? _gap8 : _gap12),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Formatters.currency(project.raisedAmount, lang),
              maxLines: 1,
              style: text.amount,
            ),
          ),
        ),
        if (rail) const SizedBox(height: _gap8),
        Text(
          '${context.tr('project.target')}: '
          '${Formatters.currency(project.targetAmount, lang)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.target,
        ),
        // The deck card opens its project on tap; a Donate button here would
        // push the chips and the next section out of the first viewport.
        if (!rail) ...[
          const SizedBox(height: _gap12),
          SizedBox(
            width: double.infinity,
            height: _donateHeight,
            child: FilledButton(
              style: FilledButton.styleFrom(
                // White 16/700 on ocean is 4.10:1; deep ocean clears AA.
                backgroundColor: context.colorScheme.onPrimaryContainer,
                minimumSize: const Size.fromHeight(_donateHeight),
                padding: const EdgeInsets.symmetric(horizontal: _padding),
              ),
              onPressed: () => context.push('/donate/${project.id}'),
              child: Text(context.tr('project.donate')),
            ),
          ),
        ],
      ],
    );
  }
}

/// Card typography derived from the app text theme. The roles carry size and
/// weight; line-height factors are what [ProjectCard.heightFor] uses.
class _CardText {
  const _CardText({
    required this.title,
    required this.compactTitle,
    required this.org,
    required this.compactOrg,
    required this.location,
    required this.percent,
    required this.amount,
    required this.compactAmount,
    required this.target,
    required this.badge,
  });

  factory _CardText.of(BuildContext context) {
    final base = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    const tabular = [FontFeature.tabularFigures()];
    return _CardText(
      title: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        height: ProjectCard._titleHeight,
        color: scheme.onSurface,
      ),
      compactTitle: base.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: ProjectCard._titleHeight,
        color: scheme.onSurface,
      ),
      org: base.bodyMedium?.copyWith(
        height: ProjectCard._orgHeight,
        color: scheme.onSurfaceVariant,
      ),
      compactOrg: base.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      location: base.bodySmall?.copyWith(
        height: ProjectCard._locationHeight,
        color: scheme.onSurfaceVariant,
      ),
      percent: base.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        height: ProjectCard._percentHeight,
        color: scheme.onPrimaryContainer,
        fontFeatures: tabular,
      ),
      amount: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        height: ProjectCard._amountHeight,
        color: scheme.primary,
        fontFeatures: tabular,
      ),
      compactAmount: base.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: ProjectCard._amountHeight,
        color: scheme.onPrimaryContainer,
        fontFeatures: tabular,
      ),
      target: base.bodySmall?.copyWith(
        height: ProjectCard._targetHeight,
        color: scheme.onSurfaceVariant,
        fontFeatures: tabular,
      ),
      badge: base.labelMedium?.copyWith(
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
    );
  }

  final TextStyle? title;
  final TextStyle? compactTitle;
  final TextStyle? org;
  final TextStyle? compactOrg;
  final TextStyle? location;
  final TextStyle? percent;
  final TextStyle? amount;
  final TextStyle? compactAmount;
  final TextStyle? target;
  final TextStyle? badge;
}

/// Small green chip used when funding has reached 100%.
class _ReachedChip extends StatelessWidget {
  const _ReachedChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        context.tr('p03_reached'),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.successDeep,
        ),
      ),
    );
  }
}

/// Category badge over the gallery: the same [CategoryIcon] artwork the rail
/// and map markers use, followed by the category name. It sits inside the
/// 16:9 gallery, so its height never adds to [ProjectCard.heightFor].
class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category, required this.text});

  final String category;
  final _CardText text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.colorScheme.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: AppColors.galleryControlShadow,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CategoryIcon(category: category, size: ProjectCard._badgeSize),
          const SizedBox(width: 4),
          Text(context.tr('cat.$category'), style: text.badge),
        ],
      ),
    );
  }
}

/// Bookmark control. One tap flips the saved id *and* writes the offline
/// snapshot the saved collection reads offline.
class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.project,
    required this.saved,
    this.surface = true,
    this.overlay = false,
    this.onSavedChanged,
  });

  final Project project;
  final bool saved;

  /// True over gallery imagery, where the icon is white on the top scrim;
  /// false on a card surface, where it uses the primary tone.
  final bool surface;

  /// Compact-card variant over the thumbnail. Uses the same bare white icon
  /// as the deck save, with a soft shadow for contrast on the imagery.
  final bool overlay;

  final VoidCallback? onSavedChanged;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.of(context).disableAnimations;
    final foreground = overlay || surface
        ? context.colorScheme.onPrimary
        : context.colorScheme.primary;

    final icon = AnimatedSwitcher(
      duration: animate ? const Duration(milliseconds: 150) : Duration.zero,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Icon(
        saved ? Icons.bookmark : Icons.bookmark_outline,
        key: ValueKey(saved),
        size: 20,
        color: foreground,
        shadows: overlay
            ? const [Shadow(color: Color(0x66000000), blurRadius: 6)]
            : null,
      ),
    );

    Future<void> toggle() async {
      final messenger = ScaffoldMessenger.maybeOf(context);

      Future<bool> save() async {
        try {
          await toggleSavedProject(project);
          return true;
        } catch (_) {
          return false;
        }
      }

      if (await save()) {
        if (context.mounted) onSavedChanged?.call();
        return;
      }

      // Saved projects are the offline promise: a silent failure would
      // let a donor believe the project is kept for later.
      if (!context.mounted || messenger == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.tr('p03_saveFailed')),
            action: SnackBarAction(
              label: context.tr('common.retry'),
              onPressed: () async {
                if (await save() && context.mounted) {
                  onSavedChanged?.call();
                }
              },
            ),
          ),
        );
    }

    // Bare icon control: 48dp target, no fill and no border.
    return IconButton(
      key: ValueKey('projectCard.save.${project.id}'),
      tooltip: context.tr(saved ? 'p03_saved' : 'p03_save'),
      isSelected: saved,
      icon: icon,
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        side: BorderSide.none,
        foregroundColor: foreground,
      ),
      onPressed: toggle,
    );
  }
}
