import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// How long the Settings page takes to ride in from the bottom edge, and back.
const Duration settingsSlideDuration = Duration(milliseconds: 300);
const Duration settingsSlideReverseDuration = Duration(milliseconds: 250);

/// Full-screen slide-up route, used by Settings so it reads like a sheet that
/// covers Profil while leaving the rest of the app's navigation untouched.
///
/// The reverse trip plays the same slide downwards, which keeps back gestures
/// and the app bar arrow symmetrical.
CustomTransitionPage<T> slideUpPage<T>({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: settingsSlideDuration,
    reverseTransitionDuration: settingsSlideReverseDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
