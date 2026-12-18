import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/error_state.dart';
import 'widgets/interest_info_sheet.dart';

/// P01 — Onboarding in two screens.
///
/// 1. What BlueTrack does, plus an optional interest picker (sorts Explore).
/// 2. Sign-in invitation: "Sign in or sign up" is the primary action,
///    "Continue as guest" the secondary one. Both complete onboarding.
///
/// Users who are already signed in skip screen 2. Profile reopens the picker
/// alone through `editInterests`.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.editInterests = false});

  final bool editInterests;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final Set<String> _selected = {};

  bool _askSignIn = false;
  bool _saving = false;
  bool _loadingPreferences = false;
  bool _preferencesError = false;

  static const _interestImages = {
    'sampah_laut': 'assets/images/interests/marine_waste.jpg',
    'terumbu_karang': 'assets/images/interests/coral_reef.jpg',
    'mangrove': 'assets/images/interests/mangrove.jpg',
    'perikanan': 'assets/images/interests/sustainable_fishery.jpg',
    'satwa_laut': 'assets/images/interests/marine_wildlife.jpg',
  };

  static const _signInImage = 'assets/images/interests/coral_reef.jpg';

  @override
  void initState() {
    super.initState();
    if (widget.editInterests) _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() {
      _loadingPreferences = true;
      _preferencesError = false;
    });
    try {
      final saved = await OnboardingState.readInterests();
      if (!mounted) return;
      setState(() {
        _selected.addAll(saved.where(AppConfig.interestIds.contains));
        _loadingPreferences = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPreferences = false;
        _preferencesError = true;
      });
    }
  }

  /// Screen 1's button: signed-in users are done, everyone else is invited to
  /// sign in first.
  void _continue() {
    if (AuthController.instance.signedIn) {
      _complete(Routes.explore);
    } else {
      setState(() => _askSignIn = true);
    }
  }

  /// Saves the interests, marks onboarding done and leaves for [location].
  /// The flag is set before `/auth` opens, otherwise the router would bounce
  /// the user back here; backing out of sign-in then lands on Explore.
  Future<void> _complete(String location) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await OnboardingState.markDone(_selected.toList());
      OnboardingController.instance.markDone();
      if (mounted) context.go(location);
    } catch (_) {
      _showSaveError();
    }
  }

  Future<void> _saveFromProfile() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await OnboardingState.saveInterests(_selected.toList());
      if (mounted) _leavePreferences();
    } catch (_) {
      _showSaveError();
    }
  }

  void _showSaveError() {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('p01.interests.saveError'))),
    );
  }

  void _leavePreferences() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  void _toggle(String id) => setState(
    () => _selected.contains(id) ? _selected.remove(id) : _selected.add(id),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.editInterests) return _buildEditInterests(context);
    if (_askSignIn) return _buildSignInChoice(context);
    return _buildIntro(context);
  }

  // --- Screen 1: intro + interests ------------------------------------------

  Widget _buildIntro(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: _FormColumn(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  children: [
                    Text(
                      'BlueTrack',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.oceanDeep,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      context.tr('p01.intro.title'),
                      key: const ValueKey('p01.intro.title'),
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('p01.intro.body'),
                      style: text.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildInterestHeader(context),
                    const SizedBox(height: 12),
                    _buildInterestTiles(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: FilledButton(
                  onPressed: _saving ? null : _continue,
                  child: Text(context.tr('common.continue')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInterestHeader(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A Wrap, not a Row: with large text the button drops to its own line
        // instead of squeezing the title to one word per line.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.tr('p01.interests.title'),
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              key: const ValueKey('p01.interests.infoButton'),
              onPressed: _saving
                  ? null
                  : () => showInterestInfoSheet(
                      context,
                      entries: [
                        for (final id in AppConfig.interestIds)
                          InterestInfoEntry(
                            id: id,
                            label: context.tr('cat.$id'),
                            description: context.tr('p01.interests.info.$id'),
                            imagePath: _interestImages[id]!,
                          ),
                      ],
                    ),
              icon: const Icon(Icons.info_outline, size: 18),
              label: Text(context.tr('p01.interests.info.button')),
            ),
          ],
        ),
        Text(
          context.tr(
            widget.editInterests
                ? 'p01.interests.editIntro'
                : 'p01.interests.intro',
          ),
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildInterestTiles() {
    return Column(
      children: [
        for (final id in AppConfig.interestIds) ...[
          if (id != AppConfig.interestIds.first) const SizedBox(height: 8),
          _InterestTile(
            id: id,
            label: context.tr('cat.$id'),
            imagePath: _interestImages[id]!,
            selected: _selected.contains(id),
            onChanged: _saving ? null : () => _toggle(id),
          ),
        ],
      ],
    );
  }

  // --- Screen 2: sign in or continue as guest -------------------------------

  Widget _buildSignInChoice(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) setState(() => _askSignIn = false);
      },
      child: Scaffold(
        body: SafeArea(
          child: _FormColumn(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            icon: const Icon(Icons.arrow_back),
                            onPressed: _saving
                                ? null
                                : () => setState(() => _askSignIn = false),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          // A decoration, not an Image: a decoded photo reports
                          // its natural height, which would push the buttons
                          // below the fold inside SliverFillRemaining.
                          child: Container(
                            key: const ValueKey('p01.signIn.image'),
                            constraints: const BoxConstraints(minHeight: 160),
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(
                                AppDimens.cardRadius,
                              ),
                              image: const DecorationImage(
                                image: AssetImage(_signInImage),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          context.tr('p01.signIn.title'),
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr('p01.signIn.body'),
                          style: text.bodyLarge?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 32),
                        FilledButton(
                          key: const ValueKey('p01.signIn.primary'),
                          onPressed: _saving
                              ? null
                              : () => _complete(Routes.auth),
                          child: Text(context.tr('p01.signIn.action')),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const ValueKey('p01.signIn.guest'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: _saving
                              ? null
                              : () => _complete(Routes.explore),
                          child: Text(context.tr('p01.signIn.guest')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Settings: edit interests ------------------------------------------------

  Widget _buildEditInterests(BuildContext context) {
    return Scaffold(
      appBar: AppPageBar(
        title: Text(context.tr('settings.interests')),
        leading: BackButton(onPressed: _leavePreferences),
      ),
      body: _preferencesError
          ? ErrorState(onRetry: _loadPreferences)
          : _loadingPreferences
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: _FormColumn(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(AppDimens.padding),
                        children: [
                          _buildInterestHeader(context),
                          const SizedBox(height: 12),
                          _buildInterestTiles(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppDimens.padding),
                      child: FilledButton(
                        onPressed: _saving ? null : _saveFromProfile,
                        child: Text(context.tr('p01.interests.save')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Caps a one-column form at 560dp so it does not stretch across a wide
/// browser window.
class _FormColumn extends StatelessWidget {
  const _FormColumn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: child,
    ),
  );
}

/// One selectable interest: photo, label and a checkbox. The whole row is the
/// tap target.
class _InterestTile extends StatelessWidget {
  const _InterestTile({
    required this.id,
    required this.label,
    required this.imagePath,
    required this.selected,
    required this.onChanged,
  });

  final String id;
  final String label;
  final String imagePath;
  final bool selected;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CheckboxListTile(
      key: ValueKey('interest.option.$id'),
      value: selected,
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      selected: selected,
      tileColor: scheme.surface,
      selectedTileColor: scheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? scheme.primary : AppColors.border),
      ),
      contentPadding: const EdgeInsets.only(left: 8, right: 4),
      secondary: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          imagePath,
          key: ValueKey('interest.image.$id'),
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox(
            width: 48,
            height: 48,
            child: ColoredBox(color: AppColors.border),
          ),
        ),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: selected ? AppColors.oceanDeep : AppColors.textPrimary,
        ),
      ),
    );
  }
}
