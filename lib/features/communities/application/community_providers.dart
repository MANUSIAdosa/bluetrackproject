import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/community_repository.dart';
import '../../explore/data/project_repository.dart';
import '../../explore/domain/project.dart';
import '../../organization/data/organization_repository.dart';
import '../../organization/domain/organization.dart';
import '../../repositories.dart';
import '../domain/community.dart';
import '../domain/community_links.dart';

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

// --- Step 3: accompanying organization and related projects ----------------

/// The app's existing organization data (P05), bound here so tests can swap
/// in an in-memory source.
final communityOrganizationRepositoryProvider =
    Provider<OrganizationRepository>((ref) => Repositories.organizations);

/// The app's existing project data (P03/P04).
final communityProjectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => Repositories.projects,
);

/// Resolves one community's `orgId` and `projectIds` against the app data.
///
/// Keyed by the [Community] instance from [communitiesProvider], so the sheet
/// and its retry read the same entry. Only listed ids are shown, in their
/// order and capped at [communityRelatedProjectLimit]; an unknown id is
/// skipped rather than replaced, so a project never appears under the wrong
/// community. Both sources are bundled assets, so this works offline.
final communityLinksProvider = FutureProvider.autoDispose
    .family<CommunityLinks, Community>((ref, community) async {
      final organizations = ref.watch(communityOrganizationRepositoryProvider);
      final projectRepository = ref.watch(communityProjectRepositoryProvider);

      // Both reads start before either is awaited.
      final orgId = community.orgId;
      final organizationFuture = orgId == null
          ? Future<Organization?>.value()
          : organizations.getById(orgId);
      final projectsFuture = Future.wait(
        community.projectIds.map(projectRepository.getProjectById),
      );

      final organization = await organizationFuture;
      final projects = <Project>[
        for (final project in await projectsFuture) ?project,
      ];
      return CommunityLinks(
        organization: organization,
        projects: projects.take(communityRelatedProjectLimit).toList(),
      );
    }, retry: (_, _) => null);
