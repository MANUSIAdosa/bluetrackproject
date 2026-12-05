import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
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

  @override
  Widget build(BuildContext context) {
    final color = unlocked ? AppColors.ocean : AppColors.inactiveTab;
    final progress = target == 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
    final status = unlocked ? openLabel : lockedLabel;

    void showDetails() => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.padding,
            0,
            AppDimens.padding,
            AppDimens.padding,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr('impact_badge_detail')),
              const SizedBox(height: AppDimens.spacingMD),
              Icon(icon, size: 64, color: color),
              Text(
                name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppDimens.spacingSM),
              Text(requirement, textAlign: TextAlign.center),
              Text(
                status,
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppDimens.spacingSM),
              ProgressBar(value: progress, height: 4),
              Text(
                context.tr('impact_badge_progress', {
                  'current': '$current',
                  'target': '$target',
                  'percent': '${(progress * 100).round()}',
                }),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      label: '$name, $status, $current dari $target',
      button: true,
      onTap: showDetails,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        onTap: showDetails,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, size: 32, color: color),
                    if (!unlocked)
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: Icon(
                          Icons.lock,
                          size: 16,
                          color: AppColors.inactiveTab,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.spacingXS),
              Text(
                name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!unlocked)
                Text(
                  '$current/$target',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              if (!unlocked) ...[
                const SizedBox(height: AppDimens.spacingXS),
                ProgressBar(value: progress, height: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
