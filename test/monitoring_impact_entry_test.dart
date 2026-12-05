import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/impact/domain/impact_overview.dart';
import 'package:blue_track/features/impact/presentation/impact_page.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/monitoring_fixtures.dart';
import 'support/test_harness.dart';

void main() {
  setUp(() => AuthController.instance.setSignedIn(true));
  tearDown(() => AuthController.instance.setSignedIn(false));

  testWidgets('Dampakku shows the Data laut entry card', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrapPage(ImpactPage(repository: FakeImpactRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data laut'), findsOneWidget);
    expect(
      find.textContaining('Lihat kondisi laut lewat lima indikator pemantauan'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('impact-sea-data')), findsOneWidget);
    expect(find.text('Pemantauan Laut'), findsOneWidget);
    expect(find.text('5 indikator · 8 stasiun · Data contoh'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Buka Pemantauan Laut')),
      findsOneWidget,
    );
  });

  testWidgets('tapping the card opens /monitoring without a redirect', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: Routes.impact,
      routes: [
        GoRoute(
          path: Routes.impact,
          builder: (context, state) =>
              ImpactPage(repository: FakeImpactRepository()),
        ),
        GoRoute(
          path: Routes.monitoring,
          builder: (context, state) =>
              const Scaffold(body: Text('monitoring-destination')),
        ),
      ],
    );

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('impact-sea-data')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('impact-sea-data')));
    await tester.pumpAndSettle();

    expect(find.text('monitoring-destination'), findsOneWidget);
  });

  testWidgets('Dampakku keeps the Data laut entry on an empty history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final empty = ImpactOverview(
      summary: const ImpactSummary(
        reports: 0,
        actions: 0,
        wasteKg: 0,
        supportAmount: 0,
      ),
      goal: const ImpactGoal(month: null, completed: 0, target: 4, progress: 0),
      sixMonths: const [],
      twelveMonths: const [],
      months: const [],
    );

    await tester.pumpWidget(
      wrapPage(
        ImpactPage(repository: FakeImpactRepository(customOverview: empty)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('impact-sea-data')));
    await tester.pumpAndSettle();

    expect(find.text('Data laut'), findsOneWidget);
    expect(find.byKey(const ValueKey('impact-sea-data')), findsOneWidget);
  });

  testWidgets('the entry card is hidden while signed out', (tester) async {
    AuthController.instance.setSignedIn(false);

    await tester.pumpWidget(
      wrapPage(ImpactPage(repository: FakeImpactRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data laut'), findsNothing);
    expect(find.byKey(const ValueKey('impact-sea-data')), findsNothing);
  });
}
