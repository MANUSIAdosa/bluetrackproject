import 'package:flutter_test/flutter_test.dart';
import 'package:blue_track/features/impact/data/impact_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('monthly rows and slider windows preserve repository totals', () async {
    final overview = await const MockImpactRepository().getOverview();
    expect(overview.months, hasLength(12));
    expect(overview.months.last.month, DateTime(2026, 10));
    expect(overview.months.last.reports, 7);
    expect(overview.months.last.actions, 5);
    expect(overview.months.last.wasteKg, 42.8);
    expect(overview.summary.reports, 40);
    expect(overview.summary.actions, 25);
    expect(overview.summary.wasteKg, 191);
    expect(overview.summary.supportAmount, 1850000);
    expect(overview.chartFor(3).map((p) => p.activityCount), [6, 9, 12]);
    expect(overview.chartFor(6).map((p) => p.activityCount), [5, 7, 7, 6, 9, 12]);
    expect(overview.chartFor(12), overview.months);

    final three = overview.summaryFor(3);
    expect(three.reports, 17);
    expect(three.actions, 10);
    expect(three.wasteKg, 93.8);
    expect(three.supportAmount, 900000);

    final six = overview.summaryFor(6);
    expect(six.reports, 27);
    expect(six.actions, 19);
    expect(six.wasteKg, 142.8);
    expect(six.supportAmount, 1300000);

    final twelve = overview.summaryFor(12);
    expect(twelve.reports, overview.summary.reports);
    expect(twelve.actions, overview.summary.actions);
    expect(twelve.wasteKg, overview.summary.wasteKg);
    expect(twelve.supportAmount, overview.summary.supportAmount);
  });
}
