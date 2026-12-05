import 'package:flutter/material.dart';

import 'app_colors.dart';

/// BlueTrack Material 3 theme.
///
/// The palette lives in [AppColors] as the source of truth; the scheme is
/// derived from it with [ColorScheme.fromSeed] and the brand roles are pinned
/// so widgets can read semantic `ColorScheme` tokens instead of raw colours.
ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.ocean,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.ocean,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFE1F0F8),
        onPrimaryContainer: AppColors.oceanDeep,
        secondary: AppColors.teal,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFE3F6F4),
        onSecondaryContainer: AppColors.tealDeep,
        tertiary: AppColors.coral,
        onTertiary: AppColors.textPrimary,
        tertiaryContainer: const Color(0xFFFFEEEC),
        onTertiaryContainer: AppColors.coralDeep,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        surfaceContainerHighest: AppColors.background,
        surfaceContainerLowest: AppColors.background,
        onSurfaceVariant: AppColors.textSecondary,
        outline: AppColors.border,
        outlineVariant: AppColors.border,
        error: AppColors.danger,
      );

  final applied = base.textTheme.apply(
    fontFamily: 'PlusJakartaSans',
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  final textTheme = applied;

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surfaceContainerLowest,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      // Match Explore's 64dp flat header: 20/800 title, 16dp gutters and the
      // same hairline under the bar.
      toolbarHeight: 64,
      titleSpacing: AppDimens.padding,
      actionsPadding: const EdgeInsets.only(right: AppDimens.padding),
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
      ),
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surface,
      hintStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimens.padding,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        borderSide: BorderSide(color: scheme.error),
      ),
    ),
    // One icon-button language: 48dp target, 20dp icon, primary foreground,
    // surface fill, 16dp radius. Selected states use the tonal container.
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(48),
        maximumSize: const Size.square(48),
        backgroundColor: scheme.surface,
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => textTheme.labelMedium!.copyWith(
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    // Medium/expanded windows use the same destinations as a rail. The label
    // roles mirror the bottom bar so the switch never changes the language.
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      labelType: NavigationRailLabelType.all,
      minWidth: 72,
      groupAlignment: -1,
      selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: textTheme.labelMedium!.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onPrimaryContainer,
      ),
      unselectedLabelTextStyle: textTheme.labelMedium!.copyWith(
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      indicatorColor: scheme.primary,
      dividerColor: Colors.transparent,
      labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w500,
      ),
    ),
    // Material 3 chip mechanics: 32dp container, 8dp corners, 18dp leading
    // icon, 8dp padding, and a leading checkmark on selected chips. The
    // selected fill uses the app's ocean container so chips, segmented buttons
    // and navigation share one selection language.
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
      secondarySelectedColor: scheme.primaryContainer,
      disabledColor: scheme.surfaceContainerHighest,
      checkmarkColor: scheme.onPrimaryContainer,
      deleteIconColor: scheme.onSurfaceVariant,
      secondaryLabelStyle: textTheme.labelLarge?.copyWith(
        color: scheme.onPrimaryContainer,
        fontWeight: FontWeight.w600,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      side: BorderSide(color: scheme.outlineVariant),
      padding: const EdgeInsets.all(8),
      elevation: 0,
      pressElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      showCheckmark: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size.fromHeight(52),
        textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: scheme.primary),
        textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.onSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      ),
    ),
  );
}
