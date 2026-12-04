import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';

/// Offline banner rendered above shell content (P00).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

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
                    child: Text(
                      context.tr('shell.offline'),
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: context.colorScheme.onSurface),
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
