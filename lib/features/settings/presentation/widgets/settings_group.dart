import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Heading of one settings group: a theme-coloured icon plus its label.
class SettingsGroupHeader extends StatelessWidget {
  const SettingsGroupHeader({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(left: AppDimens.spacingXS),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: AppDimens.spacingSM),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card container for the rows of a single group, used by Pengaturan and the
/// Profil groups so both pages share one grouping language.
///
/// Each group owns its own card, so a feature can add rows inside
/// [child] without touching the page or the other groups.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimens.padding),
  });

  final String title;
  final IconData icon;
  final Widget child;

  /// Inner spacing. Full-bleed rows (ListTile) pass [EdgeInsets.zero] so the
  /// tile's own 16dp content padding lines up with the group heading.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroupHeader(title: title, icon: icon),
        const SizedBox(height: AppDimens.spacingSM),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          // Each row is its own semantics node, not one merged card.
          semanticContainer: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
