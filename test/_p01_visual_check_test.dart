import 'dart:io';
import 'dart:typed_data';

import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/impact/presentation/impact_page.dart';
import 'package:blue_track/features/monitoring/presentation/monitoring_page.dart';
import 'package:blue_track/features/monitoring/presentation/widgets/monitoring_info_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'support/monitoring_fixtures.dart';
import 'support/test_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(wrapPage(child));
  await tester.pumpAndSettle();
}

/// Widget-test bundles only carry fonts declared in pubspec; icons fall back
/// to tofu boxes unless the framework font is registered. Locate it next to
/// the running Dart SDK and skip silently for unusual installations.
Future<void> _loadMaterialIcons() async {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    final font = File(
      '${dir.path}/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    if (font.existsSync()) {
      final bytes = await font.readAsBytes();
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
      return;
    }
    dir = dir.parent;
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'));
    await loader.load();
    await _loadMaterialIcons();
  });

  tearDown(() => AuthController.instance.setSignedIn(false));

  testWidgets('P01 monitoring visual check', (tester) async {
    await _pump(
      tester,
      MonitoringPage(repository: FakeMonitoringRepository()),
      size: const Size(390, 1700),
    );

    await expectLater(
      find.byType(MonitoringPage),
      matchesGoldenFile('goldens/p01_monitoring.png'),
    );
  });

  testWidgets('P01 monitoring info sheet visual check', (tester) async {
    await _pump(
      tester,
      MonitoringPage(repository: FakeMonitoringRepository()),
      size: const Size(390, 1200),
    );

    await tester.tap(find.byKey(const ValueKey('monitoring.openInfo')));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MonitoringInfoSheet),
      matchesGoldenFile('goldens/p01_info_sheet.png'),
    );
  });

  testWidgets('P01 monitoring chart visual check', (tester) async {
    await _pump(
      tester,
      MonitoringPage(repository: FakeMonitoringRepository()),
      size: const Size(390, 1700),
    );

    await tester.tap(find.text('12 bln'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('monitoring-chart')),
      matchesGoldenFile('goldens/p01_chart.png'),
    );
  });

  testWidgets('P01 impact entry visual check', (tester) async {
    AuthController.instance.setSignedIn(true);

    await _pump(
      tester,
      ImpactPage(repository: FakeImpactRepository()),
      size: const Size(390, 1330),
    );

    await expectLater(
      find.byType(ImpactPage),
      matchesGoldenFile('goldens/p01_impact_entry.png'),
    );
  });
}
