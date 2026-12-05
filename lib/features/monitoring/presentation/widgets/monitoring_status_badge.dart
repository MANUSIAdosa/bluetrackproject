import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/monitoring.dart';

/// Status pill for one indicator in one region.
///
/// The status is never colour-only: the pill always pairs an icon with the
/// localized word, and the semantics label repeats “Status …” so a screen
/// reader hears the same meaning. The foreground is darkened from the status
/// colour so the small label keeps a 4.5:1 contrast on its tint, while the
/// palette still comes from [AppColors].
class MonitoringStatusBadge extends StatelessWidget {
  const MonitoringStatusBadge({super.key, required this.status});

  final MonitoringStatus status;

  static IconData iconFor(MonitoringStatus status) => switch (status) {
    MonitoringStatus.baik => Icons.check_circle_outline,
    MonitoringStatus.waspada => Icons.warning_amber_rounded,
    MonitoringStatus.kritis => Icons.error_outline,
  };

  static Color colorFor(MonitoringStatus status) => switch (status) {
    MonitoringStatus.baik => AppColors.success,
    MonitoringStatus.waspada => AppColors.warning,
    MonitoringStatus.kritis => AppColors.danger,
  };

  static String labelFor(BuildContext context, MonitoringStatus status) =>
      context.tr('monitoring_status_${status.name}');

  @override
  Widget build(BuildContext context) {
    final label = labelFor(context, status);
    final base = colorFor(status);
    final readable = Color.lerp(base, AppColors.textPrimary, 0.42)!;
    final style = Theme.of(context).textTheme.labelSmall;

    return Semantics(
      label: context.tr('monitoring_statusSemantic', {'status': label}),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: base.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconFor(status), size: 14, color: readable),
            const SizedBox(width: 4),
            // Bounded so the pill never overflows its card at 200% text scale;
            // the Semantics label above already carries the full status word.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style?.copyWith(
                  color: readable,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
