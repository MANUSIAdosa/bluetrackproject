import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import 'progress_bar.dart';

class ContributionBadge extends StatelessWidget {
  const ContributionBadge({
    super.key,
    required this.name,
    required this.icon,
    required this.unlocked,
    required this.current,
    required this.target,
    required this.requirement,
    required this.openLabel,
    required this.lockedLabel,
  });

  final String name;
  final IconData icon;
  final bool unlocked;
  final int current;
  final int target;
  final String requirement;
  final String openLabel;
  final String lockedLabel;

  double get _progress =>
      target == 0 ? 1.0 : (current / target).clamp(0.0, 1.0);

  String _progressText(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return context.tr('impact_badge_progress', {
      'current': Formatters.number(current, lang),
      'target': Formatters.number(target, lang),
      'percent': Formatters.number((_progress * 100).round(), lang),
    });
  }

  void _showDetails(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = unlocked ? openLabel : lockedLabel;
    final statusColor = unlocked ? AppColors.tealDeep : AppColors.textSecondary;
    final statusIcon = unlocked
        ? Icons.check_circle_outline
        : Icons.lock_outline;
    final badgeColor = unlocked
        ? colors.onPrimaryContainer
        : colors.onSurfaceVariant;
    final progressText = _progressText(context);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            0,
            AppDimens.padding,
            AppDimens.padding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.tr('impact_badge_detail'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDimens.spacingMD),
              Icon(icon, size: 64, color: badgeColor),
              Text(
                name,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimens.spacingSM),
              Text(requirement, textAlign: TextAlign.center),
              const SizedBox(height: AppDimens.spacingXS),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 16, color: statusColor),
                  const SizedBox(width: AppDimens.spacingXS),
                  Flexible(
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimens.spacingSM),
              ProgressBar(value: _progress, height: 4),
              const SizedBox(height: AppDimens.spacingXS),
              Text(progressText),
              const SizedBox(height: AppDimens.spacingSM),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: Text(context.tr('impact.badges.close')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = unlocked ? openLabel : lockedLabel;
    final statusColor = unlocked ? AppColors.tealDeep : AppColors.textSecondary;
    final statusIcon = unlocked
        ? Icons.check_circle_outline
        : Icons.lock_outline;
    final progressText = _progressText(context);
    final semanticsLabel = unlocked
        ? '$name, $status, $requirement'
        : '$name, $status, $requirement, $progressText';

    void showDetails() => _showDetails(context);

    return Semantics(
      label: semanticsLabel,
      hint: context.tr('impact_badge_detail'),
      button: true,
      onTap: showDetails,
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: showDetails,
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.padding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: unlocked
                        ? colors.primaryContainer
                        : colors.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: unlocked
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppDimens.spacingMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppDimens.spacingXS),
                      Text(
                        requirement,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppDimens.spacingSM),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              statusIcon,
                              size: 16,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: AppDimens.spacingXS),
                          Expanded(
                            child: Text(
                              status,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!unlocked) ...[
                        const SizedBox(height: AppDimens.spacingXS),
                        Text(
                          progressText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppDimens.spacingXS),
                        ProgressBar(value: _progress, height: 4),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppDimens.spacingXS),
                Padding(
                  padding: const EdgeInsets.only(top: AppDimens.spacingXS),
                  child: Tooltip(
                    message: context.tr('impact_badge_detail'),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 24,
                      color: colors.onSurfaceVariant,
                    ),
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
