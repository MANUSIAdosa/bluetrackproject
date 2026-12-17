import 'package:flutter/material.dart';

/// BlueTrack palette: ocean blue, teal, coral.
abstract final class AppColors {
  static const Color ocean = Color(0xFF0284C7);
  static const Color oceanDeep = Color(0xFF075985);
  static const Color teal = Color(0xFF14B8A6);

  /// Text/icon teal that clears 4.5:1 on white. The bright [teal] is reserved
  /// for fills and progress ends, never for small text.
  static const Color tealDeep = Color(0xFF0F766E);
  static const Color coral = Color(0xFFFF6F61);

  /// Deep coral for small text and map pins whose white glyph must clear 3:1.
  static const Color coralDeep = Color(0xFFB5423A);

  /// Rose for coral-restoration theme labels, dots and calendar lines.
  static const Color roseDeep = Color(0xFFBE123C);

  /// Violet for wildlife-monitoring theme labels, dots and calendar lines.
  static const Color violetDeep = Color(0xFF6D28D9);
  static const Color background = Color(0xFFF6F9FC);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF16A34A);

  /// Text green for the "reached" chip; bright success is a fill/progress
  /// colour and is too light for 11px text.
  static const Color successDeep = Color(0xFF166534);
  static const Color warning = Color(0xFFF59E0B);

  /// Text/icon amber that clears 4.5:1 on white; the bright [warning] stays a
  /// fill colour for pending states.
  static const Color warningDeep = Color(0xFFB45309);
  static const Color danger = Color(0xFFDC2626);

  /// Text/icon red for labels on a danger tint; bright [danger] is a fill.
  static const Color dangerDeep = Color(0xFFB91C1C);

  /// Unselected navigation content. Slate rather than the old #94A3B8, which
  /// measured 2.56:1 on white and failed WCAG AA for both labels and icons.
  static const Color inactiveTab = Color(0xFF64748B);

  /// Functional overlays over arbitrary imagery and map pins. These are not
  /// structural elevation — see DESIGN.md's Elevation & Depth section.
  static const Color galleryTopScrim = Color(0x99000000);
  static const Color galleryControlShadow = Color(0x22000000);
  static const Color mapPinShadow = Color(0x33000000);
}

/// Semantic colour roles for widgets. `context.colorScheme` is exactly
/// `Theme.of(context).colorScheme`, kept short so feature code does not reach
/// for raw palette values.
extension AppColorScheme on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}

/// Layout constants: base padding 16dp, card radius 16dp.
abstract final class AppDimens {
  static const double padding = 16;
  static const double cardRadius = 16;
  static const double gap = 12;

  /// Shared spacing scale. Feature-local copies are token drift.
  static const double spacingXS = 4;
  static const double spacingSM = 8;
  static const double spacingMD = 12;
  static const double spacingLG = 16;
  static const double spacingXL = 24;

  /// Dialog actions must keep a finite minimum width. The global button themes
  /// use `Size.fromHeight`, i.e. an unbounded width, which makes `AlertDialog`
  /// stack its actions vertically instead of placing them side by side.
  static const Size dialogActionMinSize = Size(64, 44);
}
