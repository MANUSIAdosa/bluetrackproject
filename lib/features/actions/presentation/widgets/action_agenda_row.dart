import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/action_item.dart';
import 'action_status_chip.dart';

/// One action inside a day sheet or the "Aksi terdekat" list.
///
/// Kept as one widget so the sheet and the calendar preview cannot drift in
/// their title, time, status, location or registration treatment.
class ActionAgendaRow extends StatelessWidget {
  const ActionAgendaRow({
    super.key,
    required this.item,
    required this.now,
    required this.languageCode,
    required this.onTap,
    this.registered = false,
  });

  final ActionItem item;
  final DateTime now;
  final String languageCode;
  final VoidCallback onTap;

  /// Whether the signed-in user already joined this action.
  final bool registered;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeRange =
        '${Formatters.time(item.startsAt, languageCode)}'
        '–${Formatters.time(item.endsAt, languageCode)}';
    final meta = '$timeRange · ${context.tr('action.type.${item.type.id}')}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ActionStatusChip(status: item.statusAt(now), compact: true),
              ],
            ),
            if (registered) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  const Icon(
                    Icons.event_available,
                    size: 14,
                    color: AppColors.coralDeep,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      context.tr('action.calendar.registered'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.coralDeep,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    item.locationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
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
