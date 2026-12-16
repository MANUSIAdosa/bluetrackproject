import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/action_item.dart';
import 'action_status_chip.dart';

/// Shared column of action details used by the day sheet and the compact
/// "Aksi terdekat" preview so both surfaces cannot drift apart.
class ActionAgendaDetails extends StatelessWidget {
  const ActionAgendaDetails({
    super.key,
    required this.item,
    required this.now,
    required this.languageCode,
    required this.registered,
    required this.keyPrefix,
  });

  final ActionItem item;
  final DateTime now;
  final String languageCode;
  final bool registered;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timeRange =
        '${Formatters.time(item.startsAt, languageCode)}'
        '–${Formatters.time(item.endsAt, languageCode)}';
    final typeLabel = context.tr('action.type.${item.type.id}');
    final typeColor = actionTypeColor(item.type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                item.title,
                key: ValueKey('$keyPrefix.title.${item.id}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            // Constant trailing slot so the title width (and so the row
            // height) never changes with registration state.
            const SizedBox(width: 8),
            SizedBox(
              width: 16,
              height: 16,
              child: registered
                  ? Semantics(
                      label: context.tr('action.calendar.registered'),
                      child: Icon(
                        Icons.check_circle,
                        key: ValueKey('$keyPrefix.joined.${item.id}'),
                        size: 16,
                        color: AppColors.coralDeep,
                      ),
                    )
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: typeColor,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                typeLabel,
                key: ValueKey('$keyPrefix.type.${item.id}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: typeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ActionStatusChip(
                  status: item.statusAt(now),
                  compact: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                timeRange,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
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
    );
  }
}

/// One action inside the calendar day sheet.
///
/// The day sheet is the detailed surface: it can show the status, registration
/// state and full metadata without competing with a date. The compact
/// "Aksi terdekat" preview uses its own date-led card instead.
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: ActionAgendaDetails(
          item: item,
          now: now,
          languageCode: languageCode,
          registered: registered,
          keyPrefix: 'actions.dateSheet',
        ),
      ),
    );
  }
}
