import '../../explore/domain/project.dart';
import '../../organization/domain/organization.dart';

/// The most related projects the community detail shows.
const communityRelatedProjectLimit = 3;

/// A community's accompanying organization and related projects, resolved
/// from the app's existing organization and project data (step 3).
class CommunityLinks {
  const CommunityLinks({this.organization, this.projects = const []});

  /// Null when the community has no `orgId` or the id is unknown.
  final Organization? organization;

  /// At most [communityRelatedProjectLimit], in the community's order. Ids
  /// that do not resolve are skipped, never replaced by another project.
  final List<Project> projects;

  /// The project the support button opens the donation flow for.
  Project? get supportTarget => projects.isEmpty ? null : projects.first;

  bool get isEmpty => organization == null && projects.isEmpty;
}
