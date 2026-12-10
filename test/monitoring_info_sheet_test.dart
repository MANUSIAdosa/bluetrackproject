import 'package:blue_track/features/monitoring/presentation/monitoring_page.dart';
import 'package:blue_track/features/monitoring/presentation/widgets/monitoring_info_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/monitoring_fixtures.dart';
import 'support/test_harness.dart';

Future<void> _pumpMonitoring(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    wrapPage(MonitoringPage(repository: FakeMonitoringRepository())),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('monitoring.openInfo')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the info icon opens a 90% sheet with a drag handle', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.byType(MonitoringInfoSheet), findsOneWidget);
    final sheetSize = tester.getSize(find.byType(MonitoringInfoSheet));
    expect(sheetSize.height, closeTo(900, 1));

    final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(bottomSheet.showDragHandle, isTrue);
  });

  testWidgets('the sheet starts with the stations behind the shown region', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.text('Informasi pemantauan'), findsOneWidget);
    expect(find.text('Stasiun pemantauan'), findsOneWidget);

    // The sheet is read next to one region's numbers, so it opens on that
    // region only; the other three stay one tap away. The station list sits
    // below the method paragraph, so scroll it into the built viewport.
    final sheetScrollable = find
        .descendant(
          of: find.byType(MonitoringInfoSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    final showAllToggle = find.byKey(
      const ValueKey('monitoring.sheet.showAllStations'),
    );
    await tester.scrollUntilVisible(
      showAllToggle,
      140,
      scrollable: sheetScrollable,
    );
    await tester.pumpAndSettle();

    expect(find.text('Wilayah A · semua stasiun'), findsOneWidget);
    expect(find.text('Stasiun Bahari Utara'), findsOneWidget);
    // The fixture gives each region two stations, alternating regions.
    expect(find.text('Stasiun Muara Cemara'), findsOneWidget);
    expect(find.text('Stasiun Karang Timur'), findsNothing);

    await tester.tap(showAllToggle);
    await tester.pumpAndSettle();

    for (final name in [
      'Stasiun Bahari Selatan',
      'Stasiun Karang Timur',
      'Stasiun Karang Barat',
      'Stasiun Muara Bakau',
      'Stasiun Pulau Kecil',
      'Stasiun Teluk Dalam',
    ]) {
      await tester.scrollUntilVisible(
        find.text(name),
        140,
        scrollable: find
            .descendant(
              of: find.byType(MonitoringInfoSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text(name), findsOneWidget, reason: 'station $name missing');
    }
    // The heading follows the toggle instead of repeating every region.
    expect(find.textContaining('Semua wilayah'), findsOneWidget);
  });

  testWidgets('the sheet explains collection and defines all four terms', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.text('Cara data dikumpulkan'), findsOneWidget);
    expect(
      find.textContaining('Tim pemantauan mencatat lima indikator'),
      findsOneWidget,
    );
    final method = tester.widget<Text>(
      find.textContaining('Tim pemantauan mencatat lima indikator'),
    );
    expect(method.data, contains('delapan stasiun'));

    // The sheet scrolls; bring the definitions into the built viewport.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('monitoring.sheet.term.waste')),
      300,
      scrollable: find
          .descendant(
            of: find.byType(MonitoringInfoSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Istilah'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('monitoring.sheet.term.ph')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('monitoring.sheet.term.bleaching')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('monitoring.sheet.term.coral')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('monitoring.sheet.term.waste')),
      findsOneWidget,
    );
    expect(
      find.textContaining('pH air laut mengukur tingkat keasaman air'),
      findsOneWidget,
    );
    expect(
      find.text('Semua angka di halaman ini adalah data contoh.'),
      findsOneWidget,
    );
  });

  testWidgets('the close control is at least 48dp and works', (tester) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    final close = find.byKey(const ValueKey('monitoring.sheet.close'));
    final size = tester.getSize(close);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.byType(Tooltip), findsWidgets);

    await tester.tap(close);
    await tester.pumpAndSettle();

    expect(find.byType(MonitoringInfoSheet), findsNothing);
    expect(find.byKey(const ValueKey('monitoring-ready')), findsOneWidget);
  });

  testWidgets('closing the sheet keeps the filter and selection intact', (
    tester,
  ) async {
    await _pumpMonitoring(tester);

    await tester.tap(find.byKey(const ValueKey('monitoring.region')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wilayah C').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('12 bln'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('monitoring.indicator.waste_density')),
    );
    await tester.pumpAndSettle();

    await _openSheet(tester);
    await tester.tap(find.byKey(const ValueKey('monitoring.sheet.close')));
    await tester.pumpAndSettle();

    expect(find.text('Wilayah C'), findsOneWidget);
    expect(find.text('12 bulan terakhir · Wilayah C'), findsOneWidget);
    expect(find.text('Tren kepadatan sampah'), findsOneWidget);
    expect(find.byKey(const ValueKey('monitoring-chart')), findsOneWidget);
  });
}
