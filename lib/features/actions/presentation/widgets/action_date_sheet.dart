import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/action_item.dart';
import 'action_agenda_row.dart';

/// Localized action count used by the month header and the day sheet.
String actionCountLabel(BuildContext context, int count) {
  if (count == 1) return context.tr('action.calendar.countOne');
  return context.tr('action.calendar.count', {'n': '$count'});
}

/// Opens the agenda for one calendar day.
///
/// The sheet only reports the action the user chose; the caller pops it first
/// and then pushes the detail route. That keeps the detail page above the
/// normal navigator instead of mounting it under the modal.
Future<String?> showActionDateSheet(
  BuildContext context, {
  required DateTime day,
  required List<ActionItem> items,
  required DateTime now,
  required Set<String> joinedIds,
}) {
  final lang = Localizations.localeOf(context).languageCode;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: BoxConstraints(
      maxWidth: 640,
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    builder: (sheetContext) => _ActionDateSheet(
      day: day,
      items: items,
      now: now,
      languageCode: lang,
      joinedIds: joinedIds,
    ),
  );
}

class _ActionDateSheet extends StatelessWidget {
  const _ActionDateSheet({
    required this.day,
    required this.items,
    required this.now,
    required this.languageCode,
    required this.joinedIds,
  });

  final DateTime day;
  final List<ActionItem> items;
  final DateTime now;
  final String languageCode;
  final Set<String> joinedIds;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      key: const ValueKey('actions.dateSheet'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Formatters.date(day, languageCode),
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (items.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          actionCountLabel(context, items.length),
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('actions.dateSheet.close'),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              SizedBox(
                height: 220,
                child: EmptyState(
                  key: const ValueKey('actions.dateSheet.empty'),
                  icon: Icons.event_busy_outlined,
                  message: context.tr('action.calendar.empty'),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: scheme.outlineVariant),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ActionAgendaRow(
                      key: ValueKey('actions.dateSheet.action.${item.id}'),
                      item: item,
                      now: now,
                      languageCode: languageCode,
                      registered: joinedIds.contains(item.id),
                      onTap: () => Navigator.of(context).pop(item.id),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
