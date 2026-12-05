import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Standard top app bar for every page that uses a title bar.
///
/// It carries the same 64dp height, 20/800 title, 16dp gutters and hairline as
/// Explore, and on windows wider than 840dp it aligns the leading, title,
/// actions and bottom tabs to the same centered content column.
class AppPageBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.leadingWidth,
    this.automaticallyImplyLeading = true,
    this.onBack,
  });

  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final double? leadingWidth;
  final bool automaticallyImplyLeading;

  /// Used by the default back button. Pages with custom fallback navigation
  /// pass their own [leading] instead.
  final VoidCallback? onBack;

  static const double _maxContentWidth = 840;
  static const double _toolbarHeight = 64;

  @override
  Size get preferredSize =>
      Size.fromHeight(_toolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final inset = width > _maxContentWidth
        ? (width - _maxContentWidth) / 2
        : 0.0;

    final route = ModalRoute.of(context);
    final showBack =
        leading == null &&
        automaticallyImplyLeading &&
        (route?.impliesAppBarDismissal ?? false);
    final resolvedLeading =
        leading ?? (showBack ? BackButton(onPressed: onBack) : null);
    final hasLeading = resolvedLeading != null;
    final leadingSlot = inset + (leadingWidth ?? kToolbarHeight);

    return AppBar(
      automaticallyImplyLeading: false,
      leadingWidth: hasLeading ? leadingSlot : null,
      leading: hasLeading
          ? Padding(
              padding: EdgeInsets.only(left: inset),
              child: resolvedLeading,
            )
          : null,
      // With a leading slot the title starts after it; without one it keeps
      // the same 16dp gutter as Explore.
      titleSpacing: hasLeading ? 0 : inset + AppDimens.padding,
      actionsPadding: EdgeInsets.only(right: inset + AppDimens.padding),
      title: title,
      actions: actions,
      bottom: bottom == null
          ? null
          : PreferredSize(
              preferredSize: bottom!.preferredSize,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: bottom,
                ),
              ),
            ),
    );
  }
}
