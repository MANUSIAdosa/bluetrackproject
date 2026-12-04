import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Verification badge shown next to organizations and projects.
///
/// Tapping opens a bottom sheet explaining what verification means; pass
/// [onTap] to override that behavior (e.g. to open the organization's own
/// verification sheet with its checklist data).
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({
    super.key,
    this.compact = false,
    this.onTap,
    this.size = 16,
  });

  /// When true, renders icon-only (tight rows such as project cards).
  final bool compact;

  /// Overrides the default "open the explanation sheet" behavior.
  final VoidCallback? onTap;

  /// Compact icon footprint; the touch target stays 48dp.
  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = _buildBadge(context);
    void openExplanation() {
      final override = onTap;
      if (override != null) {
        override();
        return;
      }
      showStaticVerificationSheet(context);
    }

    if (!compact) {
      return Semantics(
        button: true,
        label: context.tr('org.verified.explanation'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: openExplanation,
          child: badge,
        ),
      );
    }

    // Keep the 16dp visual and the row height, but give the touch target a
    // 48dp area that extends beyond the badge without pushing layout.
    return Semantics(
      button: true,
      label: context.tr('org.verified.explanation'),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          badge,
          Positioned(
            left: -16,
            top: -16,
            width: 48,
            height: 48,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openExplanation,
            ),
          ),
        ],
      ),
    );
  }

  /// Visual only; interaction and semantics live in [build].
  Widget _buildBadge(BuildContext context) {
    final label = context.tr('org.verified');
    final badgeColor = context.colorScheme.onSecondaryContainer;
    return compact
        ? Icon(Icons.verified, size: size, color: badgeColor)
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: context.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 14, color: badgeColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
          );
  }
}

/// Explains the verification badge: 24dp top corners, centered drag handle,
/// dismissible by dragging down or tapping the barrier.
///
/// Private to this widget so it cannot collide with the organization-specific
/// `showVerificationSheet(context, orgId:)` in `verification_sheet.dart`.
void showStaticVerificationSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _VerificationSheet(),
  );
}

class _VerificationSheet extends StatelessWidget {
  const _VerificationSheet();

  static const _checklistKeys = [
    'org.checklist.legal',
    'org.checklist.audit',
    'org.checklist.field',
    'org.checklist.finance',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('verify.sheet.title'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('verify.sheet.body'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('org.checklist.title'),
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final key in _checklistKeys)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: context.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr(key),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
