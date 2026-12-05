import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Heading of one settings group: a theme-coloured icon plus its label.
class SettingsGroupHeader extends StatelessWidget {
  const SettingsGroupHeader({
    super.key,
    required this.title,
    required this.icon,
    this.isDestructive = false,
  });

  final String title;
  final IconData icon;

  /// Session-level actions (sign out) use the theme's error colour so they
  /// read differently from ordinary preferences.
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = isDestructive ? scheme.error : scheme.primary;

    return Padding(
      padding: const EdgeInsets.only(left: AppDimens.spacingXS),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppDimens.spacingSM),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isDestructive ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card container for the rows of a single settings group.
///
/// Each group owns its own card, so a feature can add rows inside
/// [child] without touching the page or the other groups.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.isDestructive = false,
    this.padding = const EdgeInsets.all(AppDimens.padding),
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool isDestructive;

  /// Inner spacing. Full-bleed rows (ListTile) pass [EdgeInsets.zero] so the
  /// tile's own 16dp content padding lines up with the group heading.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroupHeader(
          title: title,
          icon: icon,
          isDestructive: isDestructive,
        ),
        const SizedBox(height: AppDimens.spacingSM),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          color: isDestructive
              ? scheme.errorContainer.withValues(alpha: 0.35)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: BorderSide(
              color: isDestructive
                  ? scheme.error.withValues(alpha: 0.4)
                  : scheme.outlineVariant,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
