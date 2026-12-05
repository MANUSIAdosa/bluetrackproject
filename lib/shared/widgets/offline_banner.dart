import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';

/// Offline banner rendered above shell content (P00).
///
/// [detail] is optional extra copy for pages that can name what is stale.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.detail});

  final String? detail;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OfflineController.instance,
      builder: (context, _) {
        if (!OfflineController.instance.offline) {
          return const SizedBox.shrink();
        }
        return Material(
          color: AppColors.warning,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off,
                    size: 16,
                    color: context.colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('shell.offline'),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: context.colorScheme.onSurface),
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            detail!,
                            key: const ValueKey('offline.detail'),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: context.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
