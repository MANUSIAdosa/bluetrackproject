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

  testWidgets('the sheet names every station and its last update date', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.text('Informasi pemantauan'), findsOneWidget);
    expect(find.text('Stasiun pemantauan'), findsOneWidget);
    for (final name in [
      'Stasiun Bahari Utara',
      'Stasiun Bahari Selatan',
      'Stasiun Karang Timur',
      'Stasiun Karang Barat',
      'Stasiun Muara Cemara',
      'Stasiun Muara Bakau',
      'Stasiun Pulau Kecil',
      'Stasiun Teluk Dalam',
    ]) {
      expect(find.text(name), findsOneWidget, reason: 'station $name missing');
    }
    expect(find.textContaining('Terakhir diperbarui'), findsNWidgets(8));
  });

  testWidgets('the sheet answers what the numbers on the page mean', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    // The list can only show a label and a value, so the sheet states what
    // that value is, where the status comes from, and what a change compares.
    expect(find.text('Arti angka di halaman ini'), findsOneWidget);
    expect(
      find.textContaining('pembacaan terbaru untuk wilayah dan periode'),
      findsOneWidget,
    );
    expect(find.textContaining('mengikuti ambang baku mutu'), findsOneWidget);
    expect(
      find.textContaining('membandingkan pembacaan pertama dan terakhir'),
      findsOneWidget,
    );

    expect(find.text('Cara data dikumpulkan'), findsOneWidget);
    final method = tester.widget<Text>(
      find.byKey(const ValueKey('monitoring.sheet.methodBody')),
    );
    expect(method.data, contains('delapan stasiun'));
    expect(method.data, contains('transek bawah laut'));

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

    expect(find.text('Arti indikator'), findsOneWidget);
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
    // The glossary defines the terms; it does not repeat the indicator labels
    // the cards above already show.
    expect(
      find.descendant(
        of: find.byType(MonitoringInfoSheet),
        matching: find.text('Kepadatan sampah'),
      ),
      findsNothing,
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
