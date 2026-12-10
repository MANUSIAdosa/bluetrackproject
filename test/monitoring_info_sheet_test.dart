import 'package:blue_track/core/theme/app_colors.dart';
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

Finder get _sheetScrollable => find
    .descendant(
      of: find.byType(MonitoringInfoSheet),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 200, scrollable: _sheetScrollable);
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

  testWidgets('the sheet lists every station grouped under its region', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.text('Informasi pemantauan'), findsOneWidget);
    expect(find.text('Stasiun pemantauan'), findsOneWidget);
    // The groups speak for themselves: region name, its monitors, and when
    // each was last refreshed.

    // All eight stations are listed in one pass: four region headings and the
    // two stations behind each of them.
    for (final id in ['wilayah-a', 'wilayah-b', 'wilayah-c', 'wilayah-d']) {
      final group = find.byKey(ValueKey('monitoring.sheet.region.$id'));
      await _scrollTo(tester, group);
      expect(group, findsOneWidget);
    }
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
      await _scrollTo(tester, find.text(name));
      expect(find.text(name), findsOneWidget, reason: 'station $name missing');
    }

    // Nothing is hidden behind a filter: the region picker does not touch the
    // sheet, so there is no scope toggle left in it.
    expect(
      find.ancestor(
        of: find.textContaining('Wilayah A'),
        matching: find.byKey(
          const ValueKey('monitoring.sheet.region.wilayah-a'),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no region heading commits to a station count', (tester) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    // The section opens by saying where a region's numbers come from, so the
    // stations below read as inputs rather than as separate readings. The
    // sentence deliberately carries no count: regions can hold different
    // numbers of stations.
    expect(
      find.text('Angka tiap wilayah adalah rata-rata stasiun di wilayah itu.'),
      findsOneWidget,
    );

    // Regions may not all hold the same number of stations, so no heading
    // states one: the rows themselves show how many there are.
    for (final id in ['wilayah-a', 'wilayah-b', 'wilayah-c', 'wilayah-d']) {
      final group = find.byKey(ValueKey('monitoring.sheet.region.$id'));
      expect(
        find.descendant(of: group, matching: find.textContaining('perwakilan')),
        findsNothing,
        reason: id,
      );
    }
  });

  testWidgets('region, station, and refresh date read at three levels', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    // Region heading is the group's strongest text, the station name sits
    // under it, and the refresh date is the quietest line of the three.
    final region = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('monitoring.sheet.region.wilayah-a')),
        matching: find.text('Wilayah A'),
      ),
    );
    final station = tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const ValueKey('monitoring.sheet.region.wilayah-a')),
            matching: find.text('Stasiun Bahari Utara'),
          )
          .first,
    );
    final date = tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const ValueKey('monitoring.sheet.region.wilayah-a')),
            matching: find.textContaining('Diperbarui'),
          )
          .first,
    );

    expect(region.style!.fontSize, 13);
    expect(region.style!.fontWeight, FontWeight.w800);
    expect(station.style!.fontSize, 13);
    expect(station.style!.fontWeight, FontWeight.w600);
    expect(date.style!.fontSize, 12);
    expect(date.style!.fontWeight, isNot(FontWeight.w800));
    expect(date.style!.color, AppColors.textSecondary);
  });

  testWidgets('the station section keeps one hierarchy with the terms', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    // Section headings only; region names are labels inside the station
    // section, not a second level of headings.
    for (final heading in [
      'Cara data dikumpulkan',
      'Stasiun pemantauan',
      'Istilah',
    ]) {
      final header = tester.widget<Text>(
        find.descendant(
          of: find.byType(MonitoringInfoSheet),
          matching: find.text(heading),
        ),
      );
      expect(header.style?.fontSize, 15, reason: heading);
      expect(header.style?.fontWeight, FontWeight.w800, reason: heading);
    }
  });

  testWidgets('the sheet explains collection and defines all four terms', (
    tester,
  ) async {
    await _pumpMonitoring(tester);
    await _openSheet(tester);

    expect(find.text('Cara data dikumpulkan'), findsOneWidget);
    final method = tester.widget<Text>(
      find.textContaining('Tim lapangan mencatat lima indikator'),
    );
    expect(method.data, contains('delapan stasiun'));
    // The paragraph covers how data is measured; the definitions below say
    // what each number means.
    expect(method.data, isNot(contains('mengukur tingkat keasaman')));

    await _scrollTo(
      tester,
      find.byKey(const ValueKey('monitoring.sheet.term.waste')),
    );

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
