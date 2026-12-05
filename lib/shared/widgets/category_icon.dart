import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Icon + colour per sea category, so every surface that stands in for a
/// category (map markers, filter sheet, legend) shows the same glyph.
///
/// Category artwork lives in `assets/icons/categories/<id>.png`; a page never
/// points at a file itself, it renders [CategoryIcon]. The Material glyph is
/// the fallback while a file is missing.
///
/// The colours come from [AppColors] — the palette is fixed, not per-widget.
abstract final class CategoryIcons {
  /// The five categories of `assets/mock/filters.json`, in app order.
  static const List<String> categories = [
    'penyu',
    'karang',
    'mangrove',
    'mamalia_laut',
    'lamun',
  ];

  static const Map<String, IconData> _icons = {
    'semua': Icons.grid_view_rounded,
    'penyu': Icons.pets,
    'karang': Icons.blur_on,
    'mangrove': Icons.forest,
    'mamalia_laut': Icons.set_meal,
    'lamun': Icons.grass,
  };

  static const Map<String, Color> _colors = {
    'penyu': AppColors.teal,
    'karang': AppColors.coral,
    'mangrove': AppColors.success,
    'mamalia_laut': AppColors.ocean,
    'lamun': AppColors.oceanDeep,
  };

  /// Artwork for categories that have a bundled PNG; other ids use the glyph.
  static String? assetFor(String category) => categories.contains(category)
      ? 'assets/icons/categories/$category.png'
      : null;

  /// Generic sea icon for an unknown category, so callers never crash on data
  /// that is newer than the app.
  static IconData iconFor(String category) => _icons[category] ?? Icons.waves;

  static Color colorFor(String category) =>
      _colors[category] ?? AppColors.ocean;

  /// Fill used by map pins. Penyu and Karang use deeper variants so the white
  /// category glyph clears 3:1 on the 40dp pin; chips keep the bright identity
  /// colours because their label names the category.
  static Color pinColorFor(String category) => switch (category) {
    'penyu' => AppColors.tealDeep,
    'karang' => AppColors.coralDeep,
    _ => colorFor(category),
  };
}

/// Category artwork with the localized category name attached for screen
/// readers. Until the PNG has a frame the widget shows a neutral tinted disc,
/// so no Material glyph flashes first; ids without artwork use that disc with
/// a centered Material glyph.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.category,
    this.size = 20,
    this.color,
  });

  final String category;
  final double size;

  /// Tints the fallback glyph (map markers draw it white on a coloured pin).
  /// Category artwork renders with its own colours.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final label = context.tr('cat.$category');
    final tint = CategoryIcons.colorFor(category);
    final icon = CategoryIcons.iconFor(category);
    // "Semua" has no artwork. Draw a solid category badge with a white glyph
    // so its footprint matches the circular PNG artwork used by the other
    // categories; the tinted-disc fallback is only for unknown ids.
    if (category == 'semua') {
      return Semantics(
        label: label,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color ?? tint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(icon, size: size * 0.65, color: Colors.white),
          ),
        ),
      );
    }
    final glyph = Icon(icon, size: size * 0.7, color: color ?? tint);
    final disc = DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: glyph),
      ),
    );
    final asset = CategoryIcons.assetFor(category);
    if (asset == null) {
      return Semantics(label: label, child: disc);
    }

    // Artwork is 434 px wide but a badge/marker shows it at 20–48 dp; decode
    // at the physical size the screen actually paints.
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(dimension: size),
    );
    return Semantics(
      label: label,
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: pixels,
        cacheHeight: pixels,
        // The artwork keeps its own colours; [color] only tints the fallback.
        frameBuilder: (_, child, frame, _) =>
            frame == null ? placeholder : child,
        errorBuilder: (_, _, _) => disc,
      ),
    );
  }
}
