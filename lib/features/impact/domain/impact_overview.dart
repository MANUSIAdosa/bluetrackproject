/// One month of the signed-in user's contribution history.
class ImpactContribution {
  const ImpactContribution({
    required this.month,
    required this.reports,
    required this.actions,
    required this.wasteKg,
    required this.supportAmount,
  });

  /// First day of the month this row describes.
  final DateTime month;
  final int reports;
  final int actions;
  final double wasteKg;
  final int supportAmount;

  /// The bar height used by the monthly chart: reports plus joined actions.
  int get activityCount => reports + actions;
}

/// Totals across every month returned by the repository (12 in the mock).
class ImpactSummary {
  const ImpactSummary({
    required this.reports,
    required this.actions,
    required this.wasteKg,
    required this.supportAmount,
  });

  final int reports;
  final int actions;
  final double wasteKg;
  final int supportAmount;

  /// A user with no reports, actions, waste or support has nothing to show.
  bool get hasContributions =>
      reports > 0 || actions > 0 || wasteKg > 0 || supportAmount > 0;
}

/// Personal monthly goal for the reference month (the latest mock row).
class ImpactGoal {
  const ImpactGoal({
    required this.month,
    required this.completed,
    required this.target,
    required this.progress,
  });

  /// Reference month. Null only when the data set is empty.
  final DateTime? month;
  final int completed;
  final int target;

  /// 0.0–1.0, already clamped by the repository.
  final double progress;
}

/// Data the P09 page renders: lifetime totals, the monthly goal and both chart
/// windows.
class ImpactOverview {
  const ImpactOverview({
    required this.summary,
    required this.goal,
    required this.sixMonths,
    required this.twelveMonths,
    required this.months,
  });

  final ImpactSummary summary;
  final ImpactGoal goal;

  /// Oldest month first; filtered by the repository, never by the widget.
  final List<ImpactContribution> sixMonths;
  final List<ImpactContribution> twelveMonths;
  final List<ImpactContribution> months;

  /// A user with no contributions at all sees the empty state.
  bool get hasContributions => summary.hasContributions;

  List<ImpactContribution> chartFor(int count) =>
      months.length > count ? months.sublist(months.length - count) : months;

  /// Sums the newest [count] months so summary totals match the active chart
  /// window; returns [summary] directly when all months are included.
  ImpactSummary summaryFor(int count) {
    final slice = chartFor(count);
    if (slice.length == months.length) return summary;
    final rawWaste = slice.fold<double>(0, (sum, item) => sum + item.wasteKg);
    return ImpactSummary(
      reports: slice.fold(0, (sum, item) => sum + item.reports),
      actions: slice.fold(0, (sum, item) => sum + item.actions),
      wasteKg: (rawWaste * 1000).round() / 1000,
      supportAmount: slice.fold(0, (sum, item) => sum + item.supportAmount),
    );
  }
}
