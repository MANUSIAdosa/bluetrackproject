class ContributionBadgeProgress {
  const ContributionBadgeProgress({
    required this.id,
    required this.current,
    required this.target,
    required this.unlocked,
  });

  final String id;
  final int current;
  final int target;
  final bool unlocked;
}

List<ContributionBadgeProgress> contributionBadgeRules({
  required int reports,
  required int actions,
}) => [
  ContributionBadgeProgress(
    id: 'first_report', current: reports.clamp(0, 1), target: 1,
    unlocked: reports >= 1,
  ),
  ContributionBadgeProgress(
    id: 'five_reports', current: reports.clamp(0, 5), target: 5,
    unlocked: reports >= 5,
  ),
  ContributionBadgeProgress(
    id: 'action_participant', current: actions.clamp(0, 1), target: 1,
    unlocked: actions >= 1,
  ),
];
