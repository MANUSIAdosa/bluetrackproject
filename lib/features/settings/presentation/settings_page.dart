import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/preferences_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../data/app_info_repository.dart';
import 'widgets/settings_group.dart';

/// P17 Settings — a page of its own, pushed from Profil with a slide-up
/// transition.
///
/// Preferences are live: the language choice rebuilds the whole app through
/// [LocaleController], and the three notification switches persist
/// independently. About reads the version from the platform metadata and
/// opens the existing internal legal documents. Signed-in users also get a
/// neutral sign-out button and, below it, a quiet link to delete the account.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    this.appInfoRepository = const PackageInfoAppInfoRepository(),
    this.onSignOut,
  });

  final AppInfoRepository appInfoRepository;

  /// Test seam for the sign-out failure/loading paths. Production leaves this
  /// null so the page always uses the existing [AuthController] session.
  final Future<void> Function()? onSignOut;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final Future<String?> _versionFuture = widget.appInfoRepository
      .appVersion();

  bool _signingOut = false;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      // Deep link without history: land on Explore instead of throwing.
      context.go(Routes.explore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppPageBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _back(context),
        ),
        title: Text(context.tr('settings.title')),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          AuthController.instance,
          NotificationPreferencesController.instance,
        ]),
        // Same 840dp column as AppPageBar, so the title lines up on web.
        builder: (context, _) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.padding,
                AppDimens.spacingMD,
                AppDimens.padding,
                AppDimens.spacingXL,
              ),
              children: [
                Text(context.tr('settings.menu.description'), style: hintStyle),
                const SizedBox(height: AppDimens.spacingLG),
                SettingsGroup(
                  key: const ValueKey('settings-group-preferences'),
                  title: context.tr('settings.group.preferences'),
                  icon: Icons.tune,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LanguageTile(onTap: () => _pickLanguage(context)),
                      const Divider(
                        height: 1,
                        indent: AppDimens.padding,
                        endIndent: AppDimens.padding,
                      ),
                      ListTile(
                        key: const ValueKey('settings-interests'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.padding,
                        ),
                        leading: const Icon(Icons.interests_outlined),
                        title: Text(
                          context.tr('settings.interests'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          context.tr('settings.interests.description'),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(Routes.interests),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.spacingLG),
                SettingsGroup(
                  key: const ValueKey('settings-group-notifications'),
                  title: context.tr('settings.group.notifications'),
                  icon: Icons.notifications_outlined,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NotificationSwitchTile(
                        key: const ValueKey('settings-notif-action-reminders'),
                        titleKey: 'settings.notification.actionReminders',
                        descriptionKey:
                            'settings.notification.actionReminders.description',
                        value: NotificationPreferencesController
                            .instance
                            .actionReminders,
                        onChanged: (value) => _savePreference(
                          context,
                          () => NotificationPreferencesController.instance
                              .setActionReminders(value),
                        ),
                      ),
                      const Divider(
                        height: 1,
                        indent: AppDimens.padding,
                        endIndent: AppDimens.padding,
                      ),
                      _NotificationSwitchTile(
                        key: const ValueKey('settings-notif-project-updates'),
                        titleKey: 'settings.notification.projectUpdates',
                        descriptionKey:
                            'settings.notification.projectUpdates.description',
                        value: NotificationPreferencesController
                            .instance
                            .projectUpdates,
                        onChanged: (value) => _savePreference(
                          context,
                          () => NotificationPreferencesController.instance
                              .setProjectUpdates(value),
                        ),
                      ),
                      const Divider(
                        height: 1,
                        indent: AppDimens.padding,
                        endIndent: AppDimens.padding,
                      ),
                      _NotificationSwitchTile(
                        key: const ValueKey('settings-notif-report-status'),
                        titleKey: 'settings.notification.reportStatus',
                        descriptionKey:
                            'settings.notification.reportStatus.description',
                        value: NotificationPreferencesController
                            .instance
                            .reportStatus,
                        onChanged: (value) => _savePreference(
                          context,
                          () => NotificationPreferencesController.instance
                              .setReportStatus(value),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimens.spacingLG),
                SettingsGroup(
                  key: const ValueKey('settings-group-about'),
                  title: context.tr('settings.group.about'),
                  icon: Icons.info_outline,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FutureBuilder<String?>(
                        future: _versionFuture,
                        builder: (context, snapshot) {
                          final String version;
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            version = context.tr('common.loading');
                          } else if (snapshot.data == null ||
                              snapshot.data!.isEmpty) {
                            version = context.tr(
                              'settings.about.version.unavailable',
                            );
                          } else {
                            version = snapshot.data!;
                          }
                          return ListTile(
                            key: const ValueKey('settings-app-version'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDimens.padding,
                            ),
                            leading: const Icon(Icons.info_outline),
                            title: Text(
                              context.tr('settings.about.version'),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(version),
                          );
                        },
                      ),
                      const Divider(
                        height: 1,
                        indent: AppDimens.padding,
                        endIndent: AppDimens.padding,
                      ),
                      ListTile(
                        key: const ValueKey('settings-privacy'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.padding,
                        ),
                        leading: const Icon(Icons.shield_outlined),
                        title: Text(
                          context.tr('settings.about.privacy'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(Routes.legalPrivacy),
                      ),
                      const Divider(
                        height: 1,
                        indent: AppDimens.padding,
                        endIndent: AppDimens.padding,
                      ),
                      ListTile(
                        key: const ValueKey('settings-terms'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.padding,
                        ),
                        leading: const Icon(Icons.description_outlined),
                        title: Text(
                          context.tr('settings.about.terms'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(Routes.legalTerms),
                      ),
                    ],
                  ),
                ),
                if (AuthController.instance.signedIn) ...[
                  // Session actions sit apart from the groups: a neutral outlined
                  // button, since red is kept for the confirmation dialog, and a
                  // quiet link to the separate delete-account page.
                  const SizedBox(height: AppDimens.spacingXL),
                  OutlinedButton.icon(
                    key: const ValueKey('settings-logout'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.onSurface,
                      side: BorderSide(color: scheme.outline),
                    ),
                    onPressed: _signingOut ? null : _confirmSignOut,
                    icon: _signingOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.logout),
                    label: Text(context.tr('settings.logout')),
                  ),
                  const SizedBox(height: AppDimens.spacingLG),
                  Center(
                    child: TextButton(
                      key: const ValueKey('settings-delete-account'),
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.onSurfaceVariant,
                        textStyle: theme.textTheme.bodySmall,
                      ),
                      onPressed: _signingOut
                          ? null
                          : () => context.push(Routes.deleteAccount),
                      child: Text(context.tr('settings.deleteAccount.link')),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          key: const ValueKey('settings-logout-dialog'),
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(dialogContext.tr('settings.logout.confirmTitle')),
              ),
              IconButton(
                key: const ValueKey('settings-logout-cancel'),
                tooltip: dialogContext.tr('common.cancel'),
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(dialogContext).pop(false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          content: Text(dialogContext.tr('settings.logout.confirmBody')),
          actions: [
            FilledButton(
              key: const ValueKey('settings-logout-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dialogContext.tr('settings.logout.confirm')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    // A single in-flight sign-out: the tile is disabled and the spinner shows
    // while the token is being deleted, so double taps cannot race.
    setState(() => _signingOut = true);
    try {
      await (widget.onSignOut ?? AuthController.instance.signOut)();
      if (!mounted) return;
      // Replace the stack so Back cannot return to the authenticated Profil.
      context.go(Routes.auth);
    } catch (_) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('settings.logout.failed'))),
      );
    }
  }

  /// Language names stay in their own language, the convention users expect
  /// from a language picker ("Bahasa Indonesia", "English").
  String _languageName(BuildContext context, String code) {
    return switch (code) {
      'en' => context.tr('settings.language.english'),
      _ => context.tr('settings.language.indonesian'),
    };
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final current = Localizations.localeOf(context).languageCode;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final sheetTheme = Theme.of(sheetContext);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.padding,
                  0,
                  AppDimens.padding,
                  AppDimens.spacingSM,
                ),
                child: Text(
                  sheetContext.tr('settings.language.choose'),
                  style: sheetTheme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final locale in AppLocalizations.supportedLocales)
                ListTile(
                  key: ValueKey(
                    'settings-language-option-${locale.languageCode}',
                  ),
                  title: Text(_languageName(sheetContext, locale.languageCode)),
                  trailing: locale.languageCode == current
                      ? Icon(Icons.check, color: sheetTheme.colorScheme.primary)
                      : null,
                  onTap: () =>
                      Navigator.of(sheetContext).pop(locale.languageCode),
                ),
              const SizedBox(height: AppDimens.spacingSM),
            ],
          ),
        );
      },
    );

    if (selected == null || selected == current || !context.mounted) return;
    try {
      await LocaleController.instance.setLocale(selected);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('settings.preferences.saveFailed'))),
      );
    }
  }

  Future<void> _savePreference(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('settings.preferences.saveFailed'))),
      );
    }
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final languageName = switch (Localizations.localeOf(context).languageCode) {
      'en' => context.tr('settings.language.english'),
      _ => context.tr('settings.language.indonesian'),
    };

    return ListTile(
      key: const ValueKey('settings-language-tile'),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
      leading: const Icon(Icons.language),
      title: Text(
        context.tr('settings.language'),
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(languageName),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _NotificationSwitchTile extends StatelessWidget {
  const _NotificationSwitchTile({
    super.key,
    required this.titleKey,
    required this.descriptionKey,
    required this.value,
    required this.onChanged,
  });

  final String titleKey;
  final String descriptionKey;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppDimens.padding),
      value: value,
      onChanged: onChanged,
      title: Text(
        context.tr(titleKey),
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        context.tr(descriptionKey),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
