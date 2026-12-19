import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/skeleton.dart';
import '../../domain/community.dart';

/// Glyph and hue per focus. The hue only tints the avatar tile and the badge
/// and colours their icons; every label stays in ink, so text contrast never
/// depends on the focus colour. Deep variants keep icons above 3:1.
abstract final class CommunityFocusStyle {
  static IconData icon(CommunityFocus focus) => switch (focus) {
    CommunityFocus.nelayanKecil => Icons.phishing,
    CommunityFocus.pengelolaMangrove => Icons.forest,
    CommunityFocus.budidayaRumputLaut => Icons.spa,
    CommunityFocus.ekowisata => Icons.sailing,
  };

  static Color color(CommunityFocus focus) => switch (focus) {
    CommunityFocus.nelayanKecil => AppColors.oceanDeep,
    CommunityFocus.pengelolaMangrove => AppColors.successDeep,
    CommunityFocus.budidayaRumputLaut => AppColors.tealDeep,
    CommunityFocus.ekowisata => AppColors.warningDeep,
  };
}

ShapeBorder _cardShape(BuildContext context, {bool highlighted = false}) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      side: highlighted
          ? BorderSide(color: context.colorScheme.primary, width: 2)
          : BorderSide(color: context.colorScheme.outlineVariant),
    );

/// One community as a ledger row: identity (focus tile, name, region) above
/// its facts (focus badge, member count).
///
/// With [onTap] the whole card opens the detail: ripple on press, a chevron
/// that promises more, and a button role for screen readers. [highlighted]
/// draws an ocean outline (Material animates the change) so the card whose
/// detail is open, or was just closed, stays recognisable in the list.
class CommunityCard extends StatelessWidget {
  const CommunityCard({
    super.key,
    required this.community,
    this.query = '',
    this.onTap,
    this.highlighted = false,
  });

  final Community community;

  /// Committed search text; matching parts of the name and region are marked.
  final String query;

  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final focusLabel = context.tr(community.focus.labelKey);
    final members = Formatters.number(community.members, lang);
    final membersUnit = context.tr(
      community.members == 1
          ? 'community_member_unit_one'
          : 'community_member_unit',
    );
    final needle = normalizeCommunityQuery(query);

    final nameStyle = theme.textTheme.titleMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    final regionStyle = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card(
      key: ValueKey('community-card-${community.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: _cardShape(context, highlighted: highlighted),
      child: Semantics(
        container: true,
        button: onTap != null,
        selected: highlighted,
        onTapHint: onTap == null
            ? null
            : context.tr('community_card_open_hint'),
        label: context.tr('community_card_semantics', {
          'name': community.name,
          'region': community.region,
          'focus': focusLabel,
          'members': members,
        }),
        child: InkWell(
          onTap: onTap,
          // The card's own semantics above already describe the tap.
          excludeFromSemantics: true,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(AppDimens.padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FocusTile(focus: community.focus),
                      const SizedBox(width: AppDimens.spacingMD),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: _highlight(
                                  context,
                                  community.name,
                                  needle,
                                  nameStyle,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimens.spacingXS),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: AppDimens.spacingXS),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      children: _highlight(
                                        context,
                                        community.region,
                                        needle,
                                        regionStyle,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (onTap != null) ...[
                        const SizedBox(width: AppDimens.spacingXS),
                        // Centred on the 48dp focus tile, the chevron reads as
                        // part of the identity row: "this opens".
                        SizedBox(
                          height: 48,
                          child: Icon(
                            Icons.chevron_right,
                            color: highlighted
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppDimens.spacingMD),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: scheme.outlineVariant,
                  ),
                  const SizedBox(height: AppDimens.spacingMD),
                  // Wrap, not Row: at 200% text the badge and the figure stack
                  // instead of overflowing.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppDimens.spacingSM,
                    runSpacing: AppDimens.spacingSM,
                    children: [
                      CommunityFocusBadge(focus: community.focus),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppDimens.spacingXS),
                          // Flexible: at 200% text "128 anggota" may need a
                          // second line instead of running past the card.
                          Flexible(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: members,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurface,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  TextSpan(
                                    text: ' $membersUnit',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Splits [text] around every case-insensitive match of [needle]. Matches
  /// get a tonal mark so the user sees why a community is in the result.
  static List<InlineSpan> _highlight(
    BuildContext context,
    String text,
    String needle,
    TextStyle style,
  ) {
    final lower = text.toLowerCase();
    // Lower-casing can change length for a few scripts; fall back to plain.
    if (needle.isEmpty || lower.length != text.length) {
      return [TextSpan(text: text, style: style)];
    }

    final scheme = Theme.of(context).colorScheme;
    final marked = style.copyWith(
      color: scheme.onPrimaryContainer,
      backgroundColor: scheme.primaryContainer,
      fontWeight: FontWeight.w800,
    );
    final spans = <InlineSpan>[];
    var start = 0;
    while (true) {
      final index = lower.indexOf(needle, start);
      if (index < 0) break;
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: style));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + needle.length),
          style: marked,
        ),
      );
      start = index + needle.length;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: style));
    }
    return spans;
  }
}

/// 48dp tonal tile that identifies the focus at a glance.
class _FocusTile extends StatelessWidget {
  const _FocusTile({required this.focus});

  final CommunityFocus focus;

  @override
  Widget build(BuildContext context) {
    final color = CommunityFocusStyle.color(focus);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(CommunityFocusStyle.icon(focus), size: 24, color: color),
    );
  }
}

/// Compact, non-interactive focus token (8dp badge, not a chip).
class CommunityFocusBadge extends StatelessWidget {
  const CommunityFocusBadge({super.key, required this.focus});

  final CommunityFocus focus;

  @override
  Widget build(BuildContext context) {
    final color = CommunityFocusStyle.color(focus);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.spacingSM,
        vertical: AppDimens.spacingXS,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CommunityFocusStyle.icon(focus), size: 16, color: color),
          const SizedBox(width: AppDimens.spacingXS),
          Flexible(
            child: Text(
              context.tr(focus.labelKey),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card-shaped placeholder with the same anatomy as [CommunityCard], so the
/// list does not jump when data arrives.
class CommunityCardSkeleton extends StatelessWidget {
  const CommunityCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: context.colorScheme.surface,
      shape: _cardShape(context),
      child: const Padding(
        padding: EdgeInsets.all(AppDimens.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Skeleton(width: 48, height: 48, radius: 12),
                SizedBox(width: AppDimens.spacingMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(height: 18),
                      SizedBox(height: AppDimens.spacingSM),
                      FractionallySizedBox(
                        widthFactor: 0.6,
                        alignment: Alignment.centerLeft,
                        child: Skeleton(height: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimens.spacingXL),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Skeleton(width: 120, height: 24),
                Skeleton(width: 88, height: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
