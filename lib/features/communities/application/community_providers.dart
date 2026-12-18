import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/community_repository.dart';
import '../domain/community.dart';

/// Komunitas Pesisir state (Riverpod 3).
///
/// The list, the committed search query and the focus filter are separate
/// providers; [filteredCommunitiesProvider] derives the visible result from
/// all three, so the count and the list can never disagree. Everything is
/// autoDispose: leaving the page and coming back starts from a clean list.

/// Binds the data source once; a real API implementation replaces it here.
final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => const MockCommunityRepository(),
);

/// All communities. Automatic retries are off: after a failure the page shows
/// the error state and the user decides when to try again.
final communitiesProvider = FutureProvider.autoDispose<List<Community>>(
  (ref) => ref.watch(communityRepositoryProvider).getCommunities(),
  retry: (_, _) => null,
);

/// The search text after the page's 300 ms debounce.
final communityQueryProvider =
    NotifierProvider.autoDispose<CommunityQueryNotifier, String>(
      CommunityQueryNotifier.new,
    );

class CommunityQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
}

/// The selected focus, or null for every focus.
final communityFocusProvider =
    NotifierProvider.autoDispose<CommunityFocusNotifier, CommunityFocus?>(
      CommunityFocusNotifier.new,
    );

class CommunityFocusNotifier extends Notifier<CommunityFocus?> {
  @override
  CommunityFocus? build() => null;

  /// Selecting the active focus again clears it.
  void toggle(CommunityFocus focus) => state = state == focus ? null : focus;

  void clear() => state = null;
}

/// The communities that match the query and the focus together.
final filteredCommunitiesProvider =
    Provider.autoDispose<AsyncValue<List<Community>>>((ref) {
      final query = ref.watch(communityQueryProvider);
      final focus = ref.watch(communityFocusProvider);
      return ref
          .watch(communitiesProvider)
          .whenData(
            (all) => filterCommunities(all, query: query, focus: focus),
          );
    });
