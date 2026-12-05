import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/state/app_state.dart';
import 'core/state/preferences_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Start the independent platform reads together; on web each one is a
  // separate async bridge and running them serially added visible startup
  // time before the first frame.
  final prefsFuture = SharedPreferences.getInstance();
  final authFuture = AuthController.instance.init();

  // Local storage bootstrap: Hive for saved projects, shared_preferences for
  // onboarding flags/interests, secure storage for the auth token (via
  // AuthRepository).
  await Hive.initFlutter();
  await Hive.openBox<dynamic>(AppConfig.savedProjectsBox);
  await SavedProjectsController.instance.load();

  final prefs = await prefsFuture;
  final onboardingDone = prefs.getBool(AppConfig.onboardingDoneKey) ?? false;
  final storedLocale = prefs.getString(AppConfig.localeKey);
  LocaleController.instance.init(storedLocale);
  NotificationPreferencesController.instance.init(
    actionReminders: prefs.getBool(AppConfig.notificationActionRemindersKey),
    projectUpdates: prefs.getBool(AppConfig.notificationProjectUpdatesKey),
    reportStatus: prefs.getBool(AppConfig.notificationReportStatusKey),
  );

  await authFuture;

  // ProviderScope hosts the Riverpod state (P13 notifications among others).
  // The unread badge loads lazily when the shell/bell/notifications page first
  // watches notificationListProvider — no eager load needed here.
  runApp(ProviderScope(child: BlueTrackApp(onboardingDone: onboardingDone)));

  // Real network state so the offline banner is automatic. The controller
  // swallows platform failures, and starting it after runApp keeps its
  // best-effort check off the first-frame path.
  unawaited(OfflineController.instance.start());
}
