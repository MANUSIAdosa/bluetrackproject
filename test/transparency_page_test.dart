import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/features/donation/presentation/donate_platform_page.dart';
import 'package:blue_track/features/transparency/data/transparency_repository.dart';
import 'package:blue_track/features/transparency/domain/disbursement.dart';
import 'package:blue_track/features/transparency/presentation/transparency_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/test_harness.dart';

class _FakeTransparencyRepository implements TransparencyRepository {
  _FakeTransparencyRepository({this.overview, this.shouldThrow = false});

  final TransparencyOverview? overview;
  bool shouldThrow;

  @override
  Future<TransparencyOverview> loadOverview() async {
    if (shouldThrow) throw Exception('network error');
    return overview!;
  }
}

TransparencyOverview _sampleOverview({List<Disbursement>? items}) {
  return TransparencyOverview(
    disbursements: items ??
        [
          Disbursement(
            id: 'dis001',
            locationId: 'p01',
            category: 'Patroli dan penjagaan sarang',
            amount: 6000000,
            status: DisbursementStatus.disalurkan,
            dueDate: DateTime.utc(2026, 10, 5),
            executor: 'Yayasan Laut Biru',
            proofPhoto: '',
          ),
          Disbursement(
            id: 'dis003',
            locationId: 'p01',
            category: 'Peralatan penandaan',
            amount: 3000000,
            status: DisbursementStatus.menunggu,
            dueDate: DateTime.utc(2026, 11, 10),
            executor: 'Yayasan Laut Biru',
            proofPhoto: '',
          ),
        ],
    fundADisbursed: 6000000,
    fundAPending: 3000000,
    fundBTotal: 18500000,
    fundBAllocated: 12400000,
  );
}

void main() {
  testWidgets('renders disbursements, filters, and switches Fund A / Fund B tabs',
      (tester) async {
    final repo = _FakeTransparencyRepository(overview: _sampleOverview());
    await tester.pumpWidget(wrapPage(TransparencyPage(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('Transparansi Publik'), findsOneWidget);
    expect(find.text('Patroli dan penjagaan sarang'), findsOneWidget);
    expect(find.text('Peralatan penandaan'), findsOneWidget);

    // Filter to Disalurkan only
    await tester.tap(find.widgetWithText(ChoiceChip, 'Disalurkan'));
    await tester.pumpAndSettle();
    expect(find.text('Patroli dan penjagaan sarang'), findsOneWidget);
    expect(find.text('Peralatan penandaan'), findsNothing);

    // Switch to Kantong A tab
    await tester.tap(find.text('Kantong A'));
    await tester.pumpAndSettle();
    expect(find.text('Kantong A · Dana Program'), findsOneWidget);
    expect(find.byKey(const ValueKey('p07-fund-a-explore')), findsOneWidget);

    // Switch to Kantong B tab
    await tester.tap(find.text('Kantong B'));
    await tester.pumpAndSettle();
    expect(find.text('Kantong B · Operasional Platform'), findsOneWidget);
    expect(find.byKey(const ValueKey('p07-donate-platform-cta')), findsOneWidget);
  });

  testWidgets('shows error state and recovers on retry', (tester) async {
    final repo = _FakeTransparencyRepository(
      overview: _sampleOverview(),
      shouldThrow: true,
    );
    await tester.pumpWidget(wrapPage(TransparencyPage(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('Data transparansi gagal dimuat.'), findsOneWidget);

    repo.shouldThrow = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Patroli dan penjagaan sarang'), findsOneWidget);
  });

  testWidgets('navigates from Kantong B to /donate/platform and submits',
      (tester) async {
    final repo = _FakeTransparencyRepository(overview: _sampleOverview());
    final router = GoRouter(
      initialLocation: Routes.transparency,
      routes: [
        GoRoute(
          path: Routes.transparency,
          builder: (_, _) => TransparencyPage(repository: repo),
        ),
        GoRoute(
          path: Routes.donatePlatform,
          builder: (_, _) => const DonatePlatformPage(),
        ),
      ],
    );
    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kantong B'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('p07-donate-platform-cta')));
    await tester.pumpAndSettle();

    expect(find.text('Dukung Platform (Kantong B)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('donate-platform-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Terima kasih!'), findsOneWidget);
  });

  testWidgets('DonatePlatformPage validates minimum amount', (tester) async {
    await tester.pumpWidget(wrapPage(const DonatePlatformPage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '1000');
    await tester.tap(find.byKey(const ValueKey('donate-platform-submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Minimal dukungan'), findsOneWidget);
  });
}
