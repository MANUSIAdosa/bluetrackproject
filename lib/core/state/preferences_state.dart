import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../localization/app_localizations.dart';

/// App-wide language choice.
///
/// The app used to pin `Locale('id')` at the MaterialApp level. This controller
/// keeps the active locale in one place so every screen rebuilds when the
/// preference changes, and persists the choice so it survives a restart.
class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final LocaleController instance = LocaleController._();

  /// Indonesian is the app's primary language and the fallback whenever the
  /// stored value is missing or not supported.
  static const Locale fallbackLocale = Locale('id');

  Locale _locale = fallbackLocale;

  Locale get locale => _locale;

  /// Seeds the controller from the stored language code. Called once during
  /// startup, before the first frame, so the app never flashes the fallback.
  void init(String? languageCode) {
    final next = _resolve(languageCode);
    if (next == _locale) return;
    _locale = next;
    notifyListeners();
  }

  /// Applies and persists a language choice.
  ///
  /// The new locale is applied immediately for feedback; if persistence fails
  /// the previous locale is restored and the error is rethrown so the page can
  /// tell the user the choice was not saved.
  Future<void> setLocale(String languageCode) async {
    final next = _resolve(languageCode);
    if (next == _locale) return;

    final previous = _locale;
    _locale = next;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(
        AppConfig.localeKey,
        next.languageCode,
      );
      if (!saved) {
        throw StateError('Failed to persist the language preference');
      }
    } catch (_) {
      _locale = previous;
      notifyListeners();
      rethrow;
    }
  }

  static Locale _resolve(String? languageCode) {
    if (languageCode == null || languageCode.isEmpty) return fallbackLocale;
    for (final locale in AppLocalizations.supportedLocales) {
      if (locale.languageCode == languageCode) return locale;
    }
    return fallbackLocale;
  }

  @visibleForTesting
  void reset() => init(null);
}

/// The three notification categories exposed in Settings.
///
/// They mirror the notification types the app already produces (action
/// reminders, project/location updates and report status changes). The P13
/// list has no category filter yet, so these are stored preferences whose
/// delivery integration is documented as pending.
class NotificationPreferencesController extends ChangeNotifier {
  NotificationPreferencesController._();

  static final NotificationPreferencesController instance =
      NotificationPreferencesController._();

  bool _actionReminders = true;
  bool _projectUpdates = true;
  bool _reportStatus = true;

  bool get actionReminders => _actionReminders;
  bool get projectUpdates => _projectUpdates;
  bool get reportStatus => _reportStatus;

  /// Seeds the switches from storage. Missing values keep the current
  /// behaviour (everything enabled), so existing installs see no change.
  void init({bool? actionReminders, bool? projectUpdates, bool? reportStatus}) {
    final nextAction = actionReminders ?? true;
    final nextProject = projectUpdates ?? true;
    final nextReport = reportStatus ?? true;
    if (nextAction == _actionReminders &&
        nextProject == _projectUpdates &&
        nextReport == _reportStatus) {
      return;
    }
    _actionReminders = nextAction;
    _projectUpdates = nextProject;
    _reportStatus = nextReport;
    notifyListeners();
  }

  Future<void> setActionReminders(bool value) => _persist(
    value: value,
    current: _actionReminders,
    key: AppConfig.notificationActionRemindersKey,
    apply: (next) => _actionReminders = next,
  );

  Future<void> setProjectUpdates(bool value) => _persist(
    value: value,
    current: _projectUpdates,
    key: AppConfig.notificationProjectUpdatesKey,
    apply: (next) => _projectUpdates = next,
  );

  Future<void> setReportStatus(bool value) => _persist(
    value: value,
    current: _reportStatus,
    key: AppConfig.notificationReportStatusKey,
    apply: (next) => _reportStatus = next,
  );

  Future<void> _persist({
    required bool value,
    required bool current,
    required String key,
    required void Function(bool value) apply,
  }) async {
    if (value == current) return;

    apply(value);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setBool(key, value);
      if (!saved) {
        throw StateError('Failed to persist a notification preference');
      }
    } catch (_) {
      apply(!value);
      notifyListeners();
      rethrow;
    }
  }

  /// Removes the stored switches and returns to the defaults (all on). Used
  /// when the account is deleted.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.notificationActionRemindersKey);
    await prefs.remove(AppConfig.notificationProjectUpdatesKey);
    await prefs.remove(AppConfig.notificationReportStatusKey);
    init();
  }

  @visibleForTesting
  void reset() => init();
}
