import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Section title in the community detail: theme-coloured icon plus a bold
/// heading, the same icon + label pairing as the Profil and Pengaturan group
/// headers, one size up for a reading surface. An optional [subtitle] sits
/// under the title, aligned with its text rather than the icon.
class CommunitySectionHeading extends StatelessWidget {
  const CommunitySectionHeading({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Icon (20) plus gap (8): where the title text starts.
  static const textInset = 28.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = this.subtitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: AppDimens.spacingSM),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppDimens.spacingXS),
          Padding(
            padding: const EdgeInsets.only(left: textInset),
            child: Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
