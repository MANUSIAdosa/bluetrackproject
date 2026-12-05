import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Segmented-button styling shared by view switches.
///
/// The component still uses Material 3 defaults for shape, height, outline,
/// padding, labels and the selected check icon. Only the selected-state colour
/// is pinned to BlueTrack's ocean container so both switches match the rest of
/// the app's selection language.
ButtonStyle buildAppSegmentedButtonStyle(BuildContext context) {
  final scheme = context.colorScheme;
  return ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? scheme.primaryContainer
          : null,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? scheme.onPrimaryContainer
          : null,
    ),
  );
}
