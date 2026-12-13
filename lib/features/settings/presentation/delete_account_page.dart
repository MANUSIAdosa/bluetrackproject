import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/state/preferences_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../actions/data/action_participation_store.dart';
import '../../actions/data/action_registration_draft.dart';
import '../../actions/data/action_repository.dart';
import '../../donation/data/donation_flow_store.dart';
import '../../donation/data/donation_repositories.dart';
import '../../explore/data/saved_project_store.dart';
import '../../learn/data/saved_article_store.dart';
import '../../my_reports/data/my_reports_store.dart';
import '../../report_submit/data/report_draft_store.dart';

/// Clears everything this device keeps for the signed-in account: interests,
/// notification switches, saved projects and articles, report/action/support
/// history and in-progress drafts. The language choice is a device setting
/// and stays.
Future<void> clearLocalAccountData() async {
  await OnboardingState.saveInterests(const []);
  await NotificationPreferencesController.instance.clear();
  await SavedProjectsController.instance.clear();
  await SavedProjectStore.instance.clear();
  await SavedArticleStore.instance.clear();
  await PrefsActionParticipationStore.clearAll();
  MockActionRepository.resetSessionState();
  await InMemoryReportDraftStore.instance.clear();
  InMemoryActionRegistrationDraftStore.instance.clear();
  DonationFlowStore.instance.clear();
  DonationMemoryStore.reset();
  MyReportsStore.instance.reset();
}

/// Delete account (P17), reached only from the quiet link at the bottom of
/// Pengaturan.
///
/// Two deliberate steps guard the action: the user ticks that they understand
/// it cannot be undone, then presses the red button. Back leaves without
/// changing anything. Guests have no account, so a deep link sends them back
/// to Pengaturan.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key, this.onDelete});

  /// Test seam for the loading and failure paths. Production uses
  /// [_deleteMockAccount].
  final Future<void> Function()? onDelete;

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  bool _understood = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    if (!AuthController.instance.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(Routes.settings);
      });
    }
  }

  // TODO(auth): call the account deletion API once a backend exists. Until
  // then the mock signs out and clears what this device holds for the
  // account. Sign-out runs first: if it fails, nothing has been wiped yet,
  // and a failed wipe can be retried because the page stays open.
  static Future<void> _deleteMockAccount() async {
    await AuthController.instance.signOut();
    await clearLocalAccountData();
  }

  Future<void> _delete() async {
    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await (widget.onDelete ?? _deleteMockAccount)();
      if (!mounted) return;
      // Replace the stack so Back cannot return to the deleted account.
      context.go(Routes.explore);
      messenger.showSnackBar(
        SnackBar(content: Text(context.tr('settings.deleteAccount.done'))),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(context.tr('settings.deleteAccount.failed'))),
      );
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.5,
    );

    return Scaffold(
      appBar: AppPageBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: _deleting ? null : _back,
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.spacingXL),
              children: [
                Text(
                  context.tr('settings.deleteAccount.title'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDimens.spacingMD),
                Text(
                  context.tr('settings.deleteAccount.body'),
                  style: bodyStyle,
                ),
                const SizedBox(height: AppDimens.spacingSM),
                for (final key in const [
                  'settings.deleteAccount.itemProfile',
                  'settings.deleteAccount.itemHistory',
                  'settings.deleteAccount.itemPreferences',
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: AppDimens.spacingSM),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.remove_circle_outline,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppDimens.spacingSM),
                        Expanded(
                          child: Text(context.tr(key), style: bodyStyle),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppDimens.spacingXL),
                CheckboxListTile(
                  key: const ValueKey('delete-account-understand'),
                  value: _understood,
                  onChanged: _deleting
                      ? null
                      : (value) => setState(() => _understood = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('settings.deleteAccount.understand')),
                ),
                const SizedBox(height: AppDimens.spacingLG),
                FilledButton(
                  key: const ValueKey('delete-account-confirm'),
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  ),
                  onPressed: _understood && !_deleting ? _delete : null,
                  child: _deleting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onError,
                          ),
                        )
                      : Text(context.tr('settings.deleteAccount.action')),
                ),
                const SizedBox(height: AppDimens.spacingSM),
                TextButton(
                  key: const ValueKey('delete-account-cancel'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _deleting ? null : _back,
                  child: Text(context.tr('common.cancel')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
