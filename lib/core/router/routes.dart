/// Centralized route paths and URL builders.
///
/// The router registers the constants below and every push uses the URL
/// helpers, so no navigation code hardcodes a path string. Dynamic-path
/// constants keep their `:param` patterns; the `...Url` helpers turn an id
/// into the actual URL — parameter order can never get swapped.
abstract final class Routes {
  // --- Static paths -------------------------------------------------------
  static const onboarding = '/onboarding';
  static const auth = '/auth';
  static const explore = '/explore';
  static const impact = '/impact';
  static const monitoring = '/monitoring';
  static const restoration = '/restoration';
  static const mpa = '/mpa';
  static const transparency = '/transparency';
  static const disbursement = '$transparency/disbursements/:id';
  static String disbursementUrl(String id) =>
      '$transparency/disbursements/${Uri.encodeComponent(id)}';
  static const notifications = '/notifications';
  static const learn = '/learn';
  static const profile = '/profile';
  static const interests = '/profile/interests';
  static const settings = '/settings';
  static const deleteAccount = '/settings/delete-account';

  /// Komunitas Pesisir — coastal community directory.
  static const communities = '/communities';

  // --- Dynamic path patterns (register these) -----------------------------
  static const projectDetail = '/project/:id';
  static const orgDetail = '/org/:id';
  static const donation = '/donate/:projectId';
  static const donationStatus = '/donate/status/:donationId';

  // --- Tab Aksi & its sub-routes (provisional names) ----------------------
  // TODO(P00-part-3): provisional paths still to be agreed with the team; do
  // not remove the routes themselves.
  static const actionAgenda = '/actions';
  static const actionDetail = '/actions/:id';

  /// Full-page registration wizard for one action (P04 family).
  static const actionRegister = '/actions/:id/register';
  static const report = '/report';
  static const reportSuccess = '/report/success/:id';
  static const myReports = '/my-reports';
  static const myReportDetail = '/my-reports/:reportId';
  static const myActions = '/my-actions';
  static const communityActionApply = '/community-action/apply';
  static const donationTrace = '/support/trace/:donationId';

  // --- Existing app paths outside the Part 3 table ------------------------
  static const legalPrivacy = '/legal/privacy';
  static const legalTerms = '/legal/terms';
  static const donatePlatform = '/donate/platform';

  // --- URL helpers for the dynamic routes --------------------------------
  static String projectDetailUrl(String id) => '/project/$id';

  static String orgDetailUrl(String orgId) => '/org/$orgId';

  static String donationUrl(String projectId) => '/donate/$projectId';

  static String donationStatusUrl(String donationId) =>
      '/donate/status/$donationId';

  static String donationTraceUrl(String donationId) =>
      '/support/trace/$donationId';

  static String actionDetailUrl(String actionId) => '/actions/$actionId';

  static String actionRegisterUrl(String actionId) =>
      '/actions/$actionId/register';

  static String reportSuccessUrl(String reportId) =>
      '/report/success/$reportId';

  static String myReportDetailUrl(String reportId) => '/my-reports/$reportId';

  static String myReportDetailProofUrl(String reportId) =>
      '/my-reports/$reportId?proof=1';

  /// Whether [location] would resolve to a registered route. Segments match
  /// either literally or when the template segment is a `:param` slot. P13
  /// notification targets call this before pushing, so a mock row pointing at
  /// a route that no longer exists shows a fallback message instead of the
  /// router's raw "page not found" screen.
  static bool isKnown(String location) {
    final actual = location.split('/');
    return allRoutes.any((template) {
      final segments = template.split('/');
      if (segments.length != actual.length) return false;
      for (var i = 0; i < segments.length; i++) {
        final s = segments[i];
        if (s.startsWith(':')) continue;
        if (s != actual[i]) return false;
      }
      return true;
    });
  }

  /// Every registered route template, kept in one place so [isKnown] can never
  /// drift from the actual registration list.
  static const List<String> allRoutes = [
    onboarding,
    auth,
    explore,
    impact,
    monitoring,
    restoration,
    mpa,
    transparency,
    disbursement,
    notifications,
    learn,
    profile,
    interests,
    settings,
    deleteAccount,
    communities,
    projectDetail,
    orgDetail,
    donation,
    donationStatus,
    actionAgenda,
    actionDetail,
    actionRegister,
    report,
    reportSuccess,
    myReports,
    myReportDetail,
    myActions,
    communityActionApply,
    donationTrace,
    legalPrivacy,
    legalTerms,
    donatePlatform,
  ];
}
