import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';

/// The coral mark used by the monitoring cards and the information sheet.
///
/// The artwork is the editable `assets/icons/categories/coral.svg`; it is tinted
/// with the palette colour so it carries the same weight as the Material glyphs
/// it sits beside instead of introducing a second visual language.
///
/// The canvas of the artwork is filled edge to edge, unlike a Material glyph
/// that keeps a margin inside its box, so the picture is centred at [size]
/// rather than stretched to the space a parent hands over.
class CoralIcon extends StatelessWidget {
  const CoralIcon({super.key, required this.size, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.center,
    child: SizedBox.square(
      dimension: size,
      child: SvgPicture.asset(
        'assets/icons/categories/coral.svg',
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(
          color ?? AppColors.oceanDeep,
          BlendMode.srcIn,
        ),
      ),
    ),
  );
}
