import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/monitoring/data/monitoring_repository.dart';
import 'package:blue_track/features/monitoring/presentation/monitoring_page.dart';
import 'package:blue_track/features/monitoring/presentation/widgets/monitoring_indicator_card.dart';
import 'package:blue_track/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/monitoring_fixtures.dart';
import 'support/test_harness.dart';

const _indicatorIds = [
  'sea_surface_temperature',
  'coral_bleaching_risk',
  'sea_water_ph',
  'waste_density',
  'coral_cover',
];

Future<void> _pumpMonitoring(
  WidgetTester tester, {
  MonitoringRepository? repository,
  Locale locale = const Locale('id'),
  Size size = const Size(800, 2000),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    wrapPage(
      MonitoringPage(repository: repository ?? FakeMonitoringRepository()),
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
}

Finder _selectedCheckInside(String indicatorId) => find.descendant(
  of: find.byKey(ValueKey('monitoring.indicator.$indicatorId')),
  matching: find.byIcon(Icons.check_circle),
);

void main() {
  tearDown(() => OfflineController.instance.setOffline(false));

  testWidgets('shows skeleton cards while the dataset loads', (tester) async {
    final repository = PendingMonitoringRepository();

    await tester.pumpWidget(wrapPage(MonitoringPage(repository: repository)));
    await tester.pump();

    expect(find.byKey(const ValueKey('monitoring-loading')), findsOneWidget);
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.byKey(const ValueKey('monitoring-ready')), findsNothing);
    expect(find.text('Pemantauan Laut'), findsOneWidget);

    repository.completer.complete(buildMonitoringData());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('monitoring-loading')), findsNothing);
    expect(find.byKey(const ValueKey('monitoring-ready')), findsOneWidget);
  });

  testWidgets('renders filters, five cards, and chart without sample chip', (
    tester,
  ) async {
    await _pumpMonitoring(tester);

    expect(find.text('Pemantauan Laut'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Data contoh'),
      ),
      findsNothing,
    );
    expect(find.text('Filter'), findsOneWidget);
    expect(find.text('Wilayah'), findsOneWidget);
    expect(find.text('Periode'), findsOneWidget);
    expect(find.text('3 bln'), findsOneWidget);
    expect(find.text('6 bln'), findsOneWidget);
    expect(find.text('12 bln'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring.region')), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring.range')), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring.reset')), findsOneWidget);

    expect(find.text('Indikator'), findsOneWidget);
    expect(find.text('Ketuk kartu untuk melihat trennya.'), findsOneWidget);
    for (final id in _indicatorIds) {
      expect(
        find.byKey(ValueKey('monitoring.indicator.$id')),
        findsOneWidget,
        reason: 'card $id must be in the grid',
      );
    }
    expect(find.byType(MonitoringIndicatorCard), findsNWidgets(5));

    // The first indicator and the default 6-month window are selected.
    expect(_selectedCheckInside('sea_surface_temperature'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Tren Suhu permukaan laut'), findsOneWidget);
    expect(
      find.text('6 bulan terakhir · Wilayah A · Data contoh'),
      findsOneWidget,
    );
    expect(find.text('Satuan: °C'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-chart')), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-summary')), findsOneWidget);
    expect(
      find.textContaining('dalam 6 bulan terakhir di Wilayah A.'),
      findsOneWidget,
    );

    // Region A is “Waspada” for every indicator: status is never colour-only.
    expect(find.text('Waspada'), findsNWidgets(5));
    expect(find.byIcon(Icons.warning_amber_rounded), findsNWidgets(5));
  });

  testWidgets('tapping a card selects exactly it and redraws the chart', (
    tester,
  ) async {
    await _pumpMonitoring(tester);

    await tester.tap(
      find.byKey(const ValueKey('monitoring.indicator.coral_bleaching_risk')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tren Risiko pemutihan karang'), findsOneWidget);
    expect(_selectedCheckInside('coral_bleaching_risk'), findsOneWidget);
    expect(_selectedCheckInside('sea_surface_temperature'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.textContaining('Risiko pemutihan karang naik'), findsOneWidget);
    expect(find.textContaining('di Wilayah A.'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('monitoring.indicator.sea_water_ph')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tren pH air laut'), findsOneWidget);
    expect(_selectedCheckInside('sea_water_ph'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-chart')), findsOneWidget);
  });

  testWidgets('switching the region updates values, status badges and chart', (
    tester,
  ) async {
    await _pumpMonitoring(tester);

    await tester.tap(find.byKey(const ValueKey('monitoring.region')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wilayah C').last);
    await tester.pumpAndSettle();

    expect(find.text('Kritis'), findsNWidgets(5));
    expect(find.text('Waspada'), findsNothing);
    expect(find.byIcon(Icons.error_outline), findsNWidgets(5));
    expect(find.text('29,2 °C'), findsOneWidget);
    expect(
      find.text('6 bulan terakhir · Wilayah C · Data contoh'),
      findsOneWidget,
    );
    expect(
      find.textContaining('dalam 6 bulan terakhir di Wilayah C.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('monitoring.region')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wilayah D').last);
    await tester.pumpAndSettle();

    // Wilayah D is flat in the fixtures: status stays visible and the trend
    // sentence says “datar” instead of inventing a direction.
    expect(find.text('datar dibanding periode sebelumnya'), findsNWidgets(5));
    expect(
      find.textContaining('relatif datar dalam 6 bulan terakhir di Wilayah D.'),
      findsOneWidget,
    );
  });

  testWidgets('switching the period updates the chart window and summary', (
    tester,
  ) async {
    await _pumpMonitoring(tester);

    await tester.tap(find.text('12 bln'));
    await tester.pumpAndSettle();

    expect(
      find.text('12 bulan terakhir · Wilayah A · Data contoh'),
      findsOneWidget,
    );
    expect(
      find.textContaining('dalam 12 bulan terakhir di Wilayah A.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('monitoring-chart')), findsOneWidget);

    await tester.tap(find.text('3 bln'));
    await tester.pumpAndSettle();

    expect(
      find.text('3 bulan terakhir · Wilayah A · Data contoh'),
      findsOneWidget,
    );
    expect(
      find.textContaining('dalam 3 bulan terakhir di Wilayah A.'),
      findsOneWidget,
    );
  });

  testWidgets('reset restores defaults and gives feedback', (tester) async {
    await _pumpMonitoring(tester);

    await tester.tap(find.byKey(const ValueKey('monitoring.region')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wilayah C').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('12 bln'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('monitoring.indicator.sea_water_ph')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('monitoring.reset')));
    await tester.pumpAndSettle();

    expect(find.text('Wilayah A'), findsOneWidget);
    expect(
      find.text('6 bulan terakhir · Wilayah A · Data contoh'),
      findsOneWidget,
    );
    expect(find.text('Tren Suhu permukaan laut'), findsOneWidget);
    expect(_selectedCheckInside('sea_surface_temperature'), findsOneWidget);
    expect(find.text('Filter pemantauan diatur ulang.'), findsOneWidget);
  });

  testWidgets('empty dataset shows the empty state and its reset action', (
    tester,
  ) async {
    await _pumpMonitoring(
      tester,
      repository: FakeMonitoringRepository(
        data: buildMonitoringData(withIndicators: false),
      ),
    );

    expect(find.byKey(const ValueKey('monitoring-empty')), findsOneWidget);
    expect(
      find.text('Belum ada data indikator untuk wilayah ini.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('monitoring-ready')), findsNothing);

    await tester.tap(find.text('Atur ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Filter pemantauan diatur ulang.'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-empty')), findsOneWidget);
  });

  testWidgets('error state can retry into the ready state', (tester) async {
    final repository = FakeMonitoringRepository()..shouldFail = true;

    await _pumpMonitoring(tester, repository: repository);

    expect(find.byKey(const ValueKey('monitoring-error')), findsOneWidget);
    expect(find.text('Data pemantauan tidak dapat dimuat.'), findsOneWidget);

    repository.shouldFail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('monitoring-error')), findsNothing);
    expect(find.byKey(const ValueKey('monitoring-ready')), findsOneWidget);
    expect(repository.callCount, 2);
  });

  testWidgets('offline banner names the last dataset refresh', (tester) async {
    OfflineController.instance.setOffline(true);

    await _pumpMonitoring(tester);

    expect(
      find.text('Mode offline - menampilkan data tersimpan'),
      findsOneWidget,
    );
    expect(
      find.text('Data terakhir diperbarui 12 November 2026.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('monitoring-ready')), findsOneWidget);
  });

  testWidgets('English locale localizes the page', (tester) async {
    await _pumpMonitoring(tester, locale: const Locale('en'));

    expect(find.text('Marine Monitoring'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Sample data'),
      ),
      findsNothing,
    );
    expect(find.text('Sea surface temperature'), findsOneWidget);
    expect(find.text('Watch'), findsNWidgets(5));
    expect(find.text('Wilayah A'), findsOneWidget);
    expect(find.text('Trend for Sea surface temperature'), findsOneWidget);
    expect(
      find.text('Last 6 months · Wilayah A · Sample data'),
      findsOneWidget,
    );
    expect(
      find.textContaining('over the last 6 months in Wilayah A.'),
      findsOneWidget,
    );
  });

  testWidgets('360dp at 200% text scale does not overflow', (tester) async {
    await _pumpMonitoring(tester, size: const Size(360, 3200), textScale: 2.0);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('monitoring-ready')), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-chart')), findsOneWidget);
  });

  testWidgets('cards expose a spoken label with status and selection', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await _pumpMonitoring(tester);
    await tester.tap(
      find.byKey(const ValueKey('monitoring.indicator.sea_water_ph')),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(RegExp('pH air laut.*Status Waspada.*Terpilih')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Grafik tren pH air laut di Wilayah A')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
