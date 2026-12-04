import 'package:blue_track/core/theme/app_colors.dart';
import 'package:blue_track/shared/widgets/category_icon.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('map pins use legible deep fills for teal and coral categories', () {
    // Bright teal/coral put a white glyph below 3:1; the pin variants fix it.
    expect(CategoryIcons.pinColorFor('penyu'), AppColors.tealDeep);
    expect(CategoryIcons.pinColorFor('karang'), AppColors.coralDeep);

    // Chips and pickers keep the brighter identity colours.
    expect(CategoryIcons.colorFor('penyu'), AppColors.teal);
    expect(CategoryIcons.colorFor('karang'), AppColors.coral);
  });
}
