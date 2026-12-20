import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/state/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_page_bar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import '../../../shared/widgets/filter_chip_row.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../application/community_providers.dart';
import '../domain/community.dart';
import 'widgets/community_card.dart';
import 'widgets/community_detail_sheet.dart';

/// Komunitas Pesisir — browse, search and filter coastal communities (step 1)
/// and open one community's profile in a bottom sheet (step 2).
///
/// Reading order follows Explore: intro + sample-data marker → search →
/// focus rail → result count → cards. Everything scrolls together, so at 200%
/// text the controls never pin half the screen. The detail sheet sits on top
/// of the page, so search, filter and scroll position are untouched by it.
class CommunitiesPage extends ConsumerStatefulWidget {
  const CommunitiesPage({super.key});

  @override
  ConsumerState<CommunitiesPage> createState() => _CommunitiesPageState();
}

class _CommunitiesPageState extends ConsumerState<CommunitiesPage> {
  static const _debounce = Duration(milliseconds: 300);
  static const _allFocusId = 'semua';

  /// How long the card keeps its outline after its detail closes, so the
  /// eye lands back where it left.
  static const _returnHighlight = Duration(milliseconds: 1400);

  final _searchController = TextEditingController();
  Timer? _debounceTimer;
  Timer? _highlightTimer;

  /// The community whose detail is open, or was just closed.
  String? _highlightedId;

  /// True while a detail sheet is open; a second tap (or a quick double tap)
  /// is ignored, so only one sheet can ever be on screen.
  bool _sheetOpen = false;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _highlightTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // --- Detail sheet --------------------------------------------------------

  Future<void> _openDetail(Community community) async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    _highlightTimer?.cancel();
    // A half-typed search keeps its text; only the keyboard goes away.
    FocusScope.of(context).unfocus();
    setState(() => _highlightedId = community.id);

    try {
      final request = await showCommunityDetailSheet(
        context,
        community: community,
      );
      // The support button closed the sheet; the existing donation flow
      // opens from here, so backing out of it returns to this list with its
      // search, filter and scroll position unchanged. The guard stays up
      // until the flow is popped, so no second sheet can open under it.
      if (request != null && mounted) {
        await context.push(Routes.donationUrl(request.projectId));
      }
    } finally {
      _sheetOpen = false;
      if (mounted) {
        _highlightTimer = Timer(_returnHighlight, () {
          if (mounted) setState(() => _highlightedId = null);
        });
      }
    }
  }

  // --- Search & filter actions -------------------------------------------

  void _onQueryChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () {
      if (mounted) ref.read(communityQueryProvider.notifier).setQuery(value);
    });
  }

  /// The keyboard's search key applies the text at once, skipping the wait.
  void _commitQuery(String value) {
    _debounceTimer?.cancel();
    ref.read(communityQueryProvider.notifier).setQuery(value);
  }

  void _clearQuery() {
    _debounceTimer?.cancel();
    _searchController.clear();
    ref.read(communityQueryProvider.notifier).setQuery('');
  }

  void _clearFocus() => ref.read(communityFocusProvider.notifier).clear();

  void _resetAll() {
    _clearQuery();
    _clearFocus();
    FocusScope.of(context).unfocus();
  }

  void _onFocusSelected(String id) {
    final notifier = ref.read(communityFocusProvider.notifier);
    final focus = CommunityFocus.tryParse(id);
    if (focus == null) {
      notifier.clear();
    } else {
      notifier.toggle(focus);
    }
  }

  void _retry() => ref.invalidate(communitiesProvider);

  // --- Build ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(filteredCommunitiesProvider);
    final total = ref.watch(communitiesProvider).value?.length;
    final query = ref.watch(communityQueryProvider);
    final focus = ref.watch(communityFocusProvider);
    final hasActive =
        normalizeCommunityQuery(query).isNotEmpty || focus != null;

    return Scaffold(
      appBar: AppPageBar(title: Text(context.tr('community_title'))),
      body: Column(
        children: [
          // Pushed above the shell, so the page shows its own banner; the
          // detail says the list still works from on-device data.
          OfflineBanner(detail: context.tr('community_offline_detail')),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.padding,
                          AppDimens.spacingMD,
                          AppDimens.padding,
                          0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _Intro(),
                            const SizedBox(height: AppDimens.spacingLG),
                            _SearchField(
                              controller: _searchController,
                              onChanged: _onQueryChanged,
                              onSubmitted: _commitQuery,
                              onClear: _clearQuery,
                            ),
                            const SizedBox(height: AppDimens.spacingLG),
                            Text(
                              context.tr('community_filter_label'),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.colorScheme.onSurface,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: AppDimens.spacingXS,
                        ),
                        child: FilterChipRow(
                          key: const ValueKey('community-focus-rail'),
                          options: [
                            ChipOption(
                              id: _allFocusId,
                              label: context.tr('community_filter_all'),
                            ),
                            for (final option in CommunityFocus.values)
                              ChipOption(
                                id: option.id,
                                label: context.tr(option.labelKey),
                              ),
                          ],
                          selectedId: focus?.id ?? _allFocusId,
                          onSelected: _onFocusSelected,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.padding,
                          AppDimens.spacingSM,
                          AppDimens.padding,
                          AppDimens.spacingSM,
                        ),
                        child: _ResultsLine(
                          result: result,
                          total: total,
                          hasActive: hasActive,
                          onReset: _resetAll,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimens.padding,
                        0,
                        AppDimens.padding,
                        AppDimens.spacingXL,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          // Top-aligned so a shorter result never jumps to
                          // the middle while it fades in.
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.topCenter,
                            children: [...previous, ?current],
                          ),
                          child: _buildContent(
                            context,
                            result: result,
                            total: total,
                            query: query,
                            focus: focus,
                            hasActive: hasActive,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required AsyncValue<List<Community>> result,
    required int? total,
    required String query,
    required CommunityFocus? focus,
    required bool hasActive,
  }) {
    if (result.hasError && !result.isLoading) {
      return ListenableBuilder(
        key: const ValueKey('community-state-error'),
        listenable: OfflineController.instance,
        builder: (context, _) {
          if (OfflineController.instance.offline) {
            return EmptyState(
              key: const ValueKey('community-state-offline'),
              icon: Icons.cloud_off_outlined,
              title: context.tr('community_offline_title'),
              message: context.tr('community_offline_body'),
              actionLabel: context.tr('common.retry'),
              onAction: _retry,
            );
          }
          return ErrorState(
            message: context.tr('community_error_body'),
            onRetry: _retry,
          );
        },
      );
    }

    final communities = result.value;
    if (result.isLoading || communities == null) {
      return const _LoadingList(key: ValueKey('community-state-loading'));
    }

    if (communities.isEmpty) {
      return _EmptyResult(
        key: ValueKey('community-state-empty-$query-${focus?.id}'),
        query: query.trim(),
        focus: focus,
        datasetEmpty: total == 0,
        onReset: _resetAll,
        onClearFocus: _clearFocus,
      );
    }

    return Column(
      key: ValueKey(
        'community-list-${communities.map((c) => c.id).join(',')}-$query',
      ),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < communities.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.spacingMD),
          CommunityCard(
            community: communities[i],
            query: query,
            highlighted: communities[i].id == _highlightedId,
            onTap: () => _openDetail(communities[i]),
          ),
        ],
        const SizedBox(height: AppDimens.spacingLG),
        // Closure: the user knows the list ends here and nothing is hidden.
        Text(
          context.tr(
            hasActive ? 'community_list_end_filtered' : 'community_list_end',
          ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// One-sentence purpose plus the sample-data marker (same badge treatment as
/// Pemantauan Laut).
class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            context.tr('community_intro'),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: AppDimens.spacingSM),
        Semantics(
          label: context.tr('community_sample_semantics'),
          child: ExcludeSemantics(
            child: Container(
              key: const ValueKey('community-sample-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: context.colorScheme.surface,
                border: Border.all(color: context.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                context.tr('community_sample_badge'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tonal search field, matching Explore's header search.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimens.cardRadius),
      borderSide: side,
    );

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        key: const ValueKey('community-search'),
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: context.tr('community_search_hint'),
          hintStyle: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
          prefixIcon: Icon(
            Icons.search,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  key: const ValueKey('community-search-clear'),
                  tooltip: context.tr('community_search_clear'),
                  icon: const Icon(Icons.clear, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    side: BorderSide.none,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  onPressed: onClear,
                ),
          filled: true,
          fillColor: scheme.surfaceContainerHighest,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: border(BorderSide.none),
          enabledBorder: border(BorderSide.none),
          focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
        ),
      ),
    );
  }
}

/// Live result count with the reset action beside it while anything is
/// active, so the way back is always in view.
class _ResultsLine extends StatelessWidget {
  const _ResultsLine({
    required this.result,
    required this.total,
    required this.hasActive,
    required this.onReset,
  });

  final AsyncValue<List<Community>> result;
  final int? total;
  final bool hasActive;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = result.isLoading ? null : result.value?.length;

    final String? text;
    if (result.isLoading) {
      text = context.tr('community_results_loading');
    } else if (count == null) {
      text = null;
    } else if (hasActive) {
      text = context.tr('community_results_filtered', {
        'count': '$count',
        'total': '${total ?? count}',
      });
    } else {
      text = context.tr('community_results_all', {'count': '$count'});
    }

    return ConstrainedBox(
      // Keeps the line the same height with or without the reset button.
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                text ?? '',
                key: const ValueKey('community-results-count'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: result.isLoading
                      ? context.colorScheme.onSurfaceVariant
                      : context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          if (hasActive) ...[
            const SizedBox(width: AppDimens.spacingSM),
            TextButton.icon(
              key: const ValueKey('community-reset'),
              style: TextButton.styleFrom(
                // Deep ocean: bright ocean text is 4.10:1 on the canvas.
                foregroundColor: context.colorScheme.onPrimaryContainer,
                minimumSize: const Size(48, 48),
              ),
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt, size: 20),
              label: Text(context.tr('community_reset')),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('community_results_loading'),
      liveRegion: true,
      child: const ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CommunityCardSkeleton(),
            SizedBox(height: AppDimens.spacingMD),
            CommunityCardSkeleton(),
            SizedBox(height: AppDimens.spacingMD),
            CommunityCardSkeleton(),
          ],
        ),
      ),
    );
  }
}

/// No match. The message names what was searched and filtered, so the user
/// does not have to remember it, and offers the exact way back: reset all,
/// or, when both are active, drop only the focus and keep the search.
class _EmptyResult extends StatelessWidget {
  const _EmptyResult({
    super.key,
    required this.query,
    required this.focus,
    required this.datasetEmpty,
    required this.onReset,
    required this.onClearFocus,
  });

  final String query;
  final CommunityFocus? focus;
  final bool datasetEmpty;
  final VoidCallback onReset;
  final VoidCallback onClearFocus;

  @override
  Widget build(BuildContext context) {
    if (datasetEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: context.tr('community_empty_data_title'),
        message: context.tr('community_empty_data_body'),
      );
    }

    final focusLabel = focus == null ? '' : context.tr(focus!.labelKey);
    final hasQuery = query.isNotEmpty;
    final message = switch ((hasQuery, focus != null)) {
      (true, true) => context.tr('community_empty_both', {
        'query': query,
        'focus': focusLabel,
      }),
      (true, false) => context.tr('community_empty_query', {'query': query}),
      _ => context.tr('community_empty_focus', {'focus': focusLabel}),
    };
    final both = hasQuery && focus != null;

    return EmptyState(
      key: const ValueKey('community-state-empty'),
      icon: Icons.search_off,
      title: context.tr('community_empty_title'),
      message: message,
      actionLabel: context.tr('community_reset_all'),
      onAction: onReset,
      secondaryLabel: both ? context.tr('community_clear_focus') : null,
      onSecondary: both ? onClearFocus : null,
    );
  }
}
