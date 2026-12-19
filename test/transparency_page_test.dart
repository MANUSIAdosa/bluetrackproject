import 'dart:ui' show SemanticsAction;

import 'package:blue_track/core/router/routes.dart';
import 'package:blue_track/core/theme/app_colors.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/profile/presentation/profile_page.dart';
import 'package:blue_track/features/donation/presentation/donate_platform_page.dart';
import 'package:blue_track/features/transparency/data/transparency_repository.dart';
import 'package:blue_track/features/transparency/domain/disbursement.dart';
import 'package:blue_track/features/transparency/presentation/transparency_page.dart';
import 'package:blue_track/features/transparency/presentation/widgets/transparency_cover.dart';
import 'package:blue_track/features/transparency/presentation/disbursement_detail_page.dart';
import 'package:blue_track/shared/widgets/zoomable_photo_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    final base = overview!;
    return TransparencyOverview(
      disbursements: base.disbursements,
      fundADisbursed: base.fundADisbursed,
      fundAPending: base.fundAPending,
      fundBTotal: base.fundBTotal + PlatformDonationStore.instance.totalAdded,
      fundBAllocated: base.fundBAllocated,
    );
  }
}

TransparencyOverview _sampleOverview({List<Disbursement>? items}) {
  return TransparencyOverview(
    disbursements:
        items ??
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
            activityPhoto: 'assets/images/transparency/tagging.jpg',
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

Future<void> _tapSubmit(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('donate-platform-submit'));
  await tester.scrollUntilVisible(
    button,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
}

void main() {
  testWidgets(
    'renders disbursements, filters, and switches Fund A / Fund B tabs',
    (tester) async {
      final repo = _FakeTransparencyRepository(overview: _sampleOverview());
      await tester.pumpWidget(
        wrapPage(TransparencyPage(repository: repo, showFundTabs: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transparansi Publik'), findsOneWidget);

      // Filter to Disalurkan only, then scroll to the list below the cover.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Disalurkan'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Patroli dan penjagaan sarang'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('Patroli dan penjagaan sarang'), findsOneWidget);
      expect(find.text('Peralatan penandaan'), findsNothing);

      // Switch to Kantong A tab
      await tester.tap(find.text('Kantong A'));
      await tester.pumpAndSettle();
      expect(find.text('Kantong A · Dana Program'), findsOneWidget);
      expect(find.text('Ringkasan penggunaan dana'), findsOneWidget);
      final fundAList = find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Bagaimana dana mengalir'),
        120,
        scrollable: fundAList,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bagaimana dana mengalir'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Yang dapat Anda periksa'),
        120,
        scrollable: fundAList,
      );
      await tester.pumpAndSettle();
      expect(find.text('Yang dapat Anda periksa'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('p07-fund-a-explore')),
        120,
        scrollable: fundAList,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('p07-fund-a-explore')).hitTestable(),
        findsOneWidget,
      );

      // Switch to Kantong B tab
      await tester.tap(find.text('Kantong B'));
      await tester.pumpAndSettle();
      expect(find.text('Kantong B · Operasional Platform'), findsOneWidget);
      expect(find.text('Ringkasan dana operasional'), findsOneWidget);
      expect(find.text('Terpisah dari Kantong A'), findsWidgets);
      final fundBList = find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Bagaimana Kantong B dikelola'),
        120,
        scrollable: fundBList,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bagaimana Kantong B dikelola'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Yang dapat Anda periksa'),
        120,
        scrollable: fundBList,
      );
      await tester.pumpAndSettle();
      expect(find.text('Yang dapat Anda periksa'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('p07-donate-platform-cta')),
        120,
        scrollable: fundBList,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('p07-donate-platform-cta')).hitTestable(),
        findsOneWidget,
      );
    },
  );

  testWidgets('cover size stays consistent across transparency tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _FakeTransparencyRepository(overview: _sampleOverview());
    await tester.pumpWidget(
      wrapPage(TransparencyPage(repository: repo, showFundTabs: true)),
    );
    await tester.pumpAndSettle();
    Size? expected;
    for (final tab in ['Penyaluran', 'Kantong A', 'Kantong B']) {
      if (tab != 'Penyaluran') {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }
      final cover = find.byType(TransparencyCover);
      expect(cover, findsOneWidget);
      final size = tester.getSize(cover);
      expected ??= size;
      expect(size, expected);
    }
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

  setUp(() => PlatformDonationStore.instance.reset());
  tearDown(() => PlatformDonationStore.instance.reset());

  test(
    'bundled activity and proof assets cover all status scenarios',
    () async {
      final data = await const MockTransparencyRepository().loadOverview();
      const names = {
        'dis001': 'patrol',
        'dis002': 'training',
        'dis003': 'tagging',
        'dis004': 'volunteers',
        'dis005': 'monitoring',
        'dis006': 'nest',
      };
      const proofs = {
        'dis001': 'assets/images/transparency/proof_nest.jpg',
        'dis004': 'assets/images/transparency/proof_mangrove.jpg',
      };
      expect(data.disbursements.map((d) => d.id), unorderedEquals(names.keys));
      expect(
        data.disbursements
            .where((d) => d.isDisbursed && d.proofPhoto.isNotEmpty)
            .map((d) => d.id),
        unorderedEquals(proofs.keys),
      );
      for (final entry in data.disbursements) {
        expect(
          entry.activityPhoto,
          'assets/images/transparency/${names[entry.id]}.jpg',
        );
        expect(entry.proofPhoto, proofs[entry.id] ?? '');
      }
      for (final path in [
        ...data.disbursements.map((d) => d.activityPhoto),
        ...proofs.values,
        'assets/images/interests/coral_reef.jpg',
        for (final name in ['servers', 'coast', 'review'])
          'assets/images/transparency/$name.jpg',
      ]) {
        final bytes = await rootBundle.load(path);
        expect(bytes.getUint16(0), 0xffd8, reason: path);
      }
    },
  );

  test('bundled ledger reconciles and support only affects Fund B', () async {
    const repo = MockTransparencyRepository();
    final before = await repo.loadOverview();
    expect(before.fundADisbursed, 15500000);
    expect(before.fundAPending, 3800000);
    expect(
      before.disbursements
          .where((d) => !d.isDisbursed)
          .every((d) => d.proofPhoto.isEmpty),
      isTrue,
    );
    PlatformDonationStore.instance.recordContribution(10000);
    final after = await repo.loadOverview();
    expect(after.fundATotal, before.fundATotal);
    expect(after.fundBRemaining, before.fundBRemaining + 10000);
  });

  test('malformed ledger entries cannot silently change totals', () {
    final row = {
      'id': 'd1',
      'locationId': 'p01',
      'category': 'Test',
      'amount': 10000,
      'status': 'menunggu',
      'dueDate': '2026-10-05T08:00:00Z',
      'executor': 'Test',
    };
    expect(Disbursement.fromJson(row).amount, 10000);
    for (final bad in [
      {'amount': -1},
      {'amount': 1.2},
      {'status': 'unknown'},
      {'id': ' '},
      {'dueDate': '2026-02-31T08:00:00Z'},
    ]) {
      expect(
        () => Disbursement.fromJson({...row, ...bad}),
        throwsA(anyOf(isA<FormatException>(), isA<ArgumentError>())),
      );
    }
  });

  testWidgets('offline empty ledger is distinct from a filtered result', (
    tester,
  ) async {
    OfflineController.instance.setOffline(true);
    addTearDown(() => OfflineController.instance.setOffline(false));
    await tester.pumpWidget(
      wrapPage(
        TransparencyPage(
          repository: _FakeTransparencyRepository(
            overview: _sampleOverview(items: []),
          ),
        ),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Offline mode'), findsOneWidget);
    expect(find.text('No disbursement records yet.'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets(
    'direct support link: reject pasted sign, lock monthly submission and return safely',
    (tester) async {
      final router = GoRouter(
        initialLocation: Routes.donatePlatform,
        routes: [
          GoRoute(
            path: Routes.donatePlatform,
            builder: (_, _) => const DonatePlatformPage(),
          ),
          GoRoute(
            path: Routes.transparency,
            builder: (_, _) => TransparencyPage(
              repository: _FakeTransparencyRepository(
                overview: _sampleOverview(),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();
      final submit = find.byKey(const ValueKey('donate-platform-submit'));
      await tester.enterText(find.byType(TextField), '-10000');
      await _tapSubmit(tester);
      await tester.pumpAndSettle();
      expect(PlatformDonationStore.instance.totalAdded, 0);
      await tester.tap(find.text('Bulanan'));
      await tester.enterText(find.byType(TextField), '10000');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await tester.pumpAndSettle();
      expect(PlatformDonationStore.instance.totalAdded, 10000);
      expect(find.textContaining('Bulanan'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('donate-platform-done')));
      await tester.pumpAndSettle();
      expect(find.byType(TransparencyPage), findsOneWidget);
    },
  );

  testWidgets('navigates from Kantong B to /donate/platform and updates total', (
    tester,
  ) async {
    final repo = _FakeTransparencyRepository(overview: _sampleOverview());
    final router = GoRouter(
      initialLocation: Routes.profile,
      routes: [
        GoRoute(path: Routes.profile, builder: (_, _) => const ProfilePage()),
        GoRoute(
          path: Routes.disbursement,
          builder: DisbursementDetailPage.fromRoute,
        ),
        GoRoute(
          path: Routes.projectDetail,
          builder: (_, state) => Scaffold(
            appBar: AppBar(title: Text(state.pathParameters['id']!)),
          ),
        ),
        GoRoute(
          path: Routes.transparency,
          builder: (_, _) =>
              TransparencyPage(repository: repo, showFundTabs: true),
        ),
        GoRoute(
          path: Routes.donatePlatform,
          builder: (_, _) => const DonatePlatformPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    final shortcut = find.byKey(
      const ValueKey('profile-shortcut-transparency'),
    );
    await tester.ensureVisible(shortcut);
    await tester.tap(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Total dari 1 penyaluran'), findsOneWidget);
    expect(find.text('Rp3.000.000'), findsNWidgets(2));
    await tester.tap(find.text('Peralatan penandaan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Jadwal Penyaluran'), 120);
    await tester.pumpAndSettle();
    expect(find.text('Jadwal Penyaluran'), findsOneWidget);
    expect(find.textContaining('10 Nov 2026'), findsOneWidget);
    expect(find.text('Detail Penyaluran'), findsOneWidget);
    expect(find.byKey(const ValueKey('p07-detail-schedule')), findsOneWidget);
    expect(find.byKey(const ValueKey('p07-detail-proof')), findsNothing);
    expect(find.text('Bukti Penyaluran'), findsNothing);
    expect(find.byIcon(Icons.receipt_long_outlined), findsNothing);
    expect(find.text('Foto bukti belum diunggah.'), findsNothing);
    await tester.tap(find.text('Lihat Proyek'));
    await tester.pumpAndSettle();
    expect(find.text('p01'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Detail Penyaluran'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Total dari 1 penyaluran'), findsOneWidget);
    expect(find.text('Patroli dan penjagaan sarang'), findsNothing);
    await tester.tap(find.text('Kantong B'));
    await tester.pumpAndSettle();
    expect(find.text('Rp18.500.000'), findsOneWidget);
    final fundBList = find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('p07-donate-platform-cta')),
      120,
      scrollable: fundBList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('p07-donate-platform-cta')));
    await tester.pumpAndSettle();

    expect(find.text('Dukung Platform (Kantong B)'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('p07-donate-platform-cta')),
      120,
      scrollable: fundBList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('p07-donate-platform-cta')));
    await tester.pumpAndSettle();
    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Terima kasih!'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('donate-platform-done')));
    await tester.pumpAndSettle();

    // Returning refreshes Kantong B total (18.500.000 + default preset 50.000)
    await tester.tap(find.text('Kantong B'));
    await tester.pumpAndSettle();
    final updatedFundBList = find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first;
    expect(find.text('Rp6.150.000'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Rp18.550.000'),
      120,
      scrollable: updatedFundBList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp18.550.000'), findsOneWidget);
    await tester.tap(find.text('Kantong A'));
    await tester.pumpAndSettle();
    expect(find.text('Rp9.000.000'), findsOneWidget);
  });

  testWidgets(
    'detail shows the empty proof fallback and preserves scroll on return',
    (tester) async {
      final repo = _FakeTransparencyRepository(overview: _sampleOverview());
      tester.view.physicalSize = const Size(320, 450);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: Routes.transparency,
        routes: [
          GoRoute(
            path: Routes.transparency,
            builder: (_, _) => TransparencyPage(repository: repo),
          ),
          GoRoute(
            path: Routes.disbursement,
            builder: DisbursementDetailPage.fromRoute,
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(wrapRouter(router));
      await tester.pumpAndSettle();
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Penyaluran'), findsOneWidget);
      expect(
        tester.widget<TabBarView>(find.byType(TabBarView)).children,
        hasLength(3),
      );
      final card = find.text('Patroli dan penjagaan sarang');
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(card).dy;

      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      await tester.tap(find.text('Patroli dan penjagaan sarang'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('p07-detail-summary')), findsOneWidget);
      expect(find.text('Lihat Proyek').hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Bukti Penyaluran'), 100);
      await tester.pumpAndSettle();
      expect(find.text('Bukti Penyaluran'), findsOneWidget);
      expect(find.text('Foto bukti belum diunggah.'), findsOneWidget);
      expect(find.byKey(const ValueKey('p07-detail-proof')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('p07-detail-info')),
        100,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('p07-detail-info')), findsOneWidget);
      expect(find.text('Jadwal Penyaluran'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(card).dy, y);
    },
  );

  testWidgets('only loaded proof can open the zoom viewer', (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    final logicalWidth =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final cacheWidth =
        (((logicalWidth.clamp(0.0, 640.0) - AppDimens.padding * 2) *
                    tester.view.devicePixelRatio)
                .round()
                .clamp(1, 1600))
            .toInt();
    for (final path in [
      'missing.jpg',
      'assets/mock/report_photo_coral_reef.png',
    ]) {
      final item = Disbursement(
        id: 'proof',
        locationId: '',
        category: 'Karang',
        amount: 50000,
        status: DisbursementStatus.disalurkan,
        dueDate: DateTime.utc(2026, 10, 5),
        executor: 'Yayasan Laut Biru',
        proofPhoto: path,
      );
      if (path != 'missing.jpg') {
        await tester.runAsync(
          () => precacheImage(
            ResizeImage(AssetImage(path), width: cacheWidth),
            tester.element(find.byType(DisbursementDetailPage)),
          ),
        );
      }
      await tester.pumpWidget(
        wrapPage(DisbursementDetailPage(id: item.id, item: item)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lihat Proyek'), findsNothing);
      if (path == 'missing.jpg') {
        expect(find.text('Foto bukti tidak dapat dimuat.'), findsOneWidget);
        continue;
      }
      expect(find.byIcon(Icons.zoom_in), findsNWidgets(2));
      final zoomNode = tester.getSemantics(
        find.bySemanticsLabel('Perbesar foto bukti'),
      );
      expect(
        zoomNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      final zoom = find.text('Perbesar foto bukti');
      await tester.ensureVisible(zoom);
      await tester.pumpAndSettle();
      await tester.tap(zoom);
      await tester.pumpAndSettle();
      expect(find.byType(ZoomablePhotoViewer), findsOneWidget);
    }
    semanticsHandle.dispose();
  });

  testWidgets(
    'detail shows activity photo with illustration caption and zoom',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      final logicalWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final cacheWidth =
          (((logicalWidth.clamp(0.0, 640.0) - AppDimens.padding * 2) *
                      tester.view.devicePixelRatio)
                  .round()
                  .clamp(1, 1600))
              .toInt();
      for (final status in DisbursementStatus.values) {
        final item = Disbursement(
          id: 'activity-${status.name}',
          locationId: '',
          category: 'Patroli dan penjagaan sarang',
          amount: 5000000,
          status: status,
          dueDate: DateTime.utc(2026, 10, 5),
          executor: 'Yayasan Laut Biru',
          activityPhoto: 'assets/images/transparency/patrol.jpg',
          proofPhoto: '',
        );
        await tester.pumpWidget(
          wrapPage(
            DisbursementDetailPage(
              key: ValueKey(item.id),
              id: item.id,
              item: item,
            ),
          ),
        );
        await tester.pump();
        final context = tester.element(find.byType(DisbursementDetailPage));
        await tester.runAsync(
          () => precacheImage(
            ResizeImage(AssetImage(item.activityPhoto), width: cacheWidth),
            context,
          ),
        );
        await tester.pumpAndSettle();
        if (status == DisbursementStatus.disalurkan) {
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('p07-detail-proof')),
            120,
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('p07-detail-proof')),
            findsOneWidget,
          );
        } else {
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('p07-detail-schedule')),
            120,
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('p07-detail-proof')), findsNothing);
          expect(
            find.byKey(const ValueKey('p07-detail-schedule')),
            findsOneWidget,
          );
        }
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('p07-detail-activity')),
          120,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('p07-detail-activity')),
          findsOneWidget,
        );
        expect(
          find.text('Foto ilustrasi, bukan bukti penyaluran.'),
          findsOneWidget,
        );
        final zoom = find.text('Perbesar foto kegiatan');
        await tester.ensureVisible(zoom);
        await tester.pumpAndSettle();
        final zoomNode = tester.getSemantics(
          find.ancestor(of: zoom, matching: find.byType(Semantics)).first,
        );
        expect(
          zoomNode.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(zoom);
        await tester.pumpAndSettle();
        expect(find.byType(ZoomablePhotoViewer), findsOneWidget);
        final closeButton = tester.widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.close),
        );
        expect(
          closeButton.style?.backgroundColor?.resolve(const <WidgetState>{}),
          Colors.transparent,
        );
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
      }
      semanticsHandle.dispose();
    },
  );

  testWidgets('presets align in pairs and preview follows valid input', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrapPage(const DonatePlatformPage()));
    await tester.pumpAndSettle();
    final presets = find.byType(OutlinedButton);
    expect(presets, findsNWidgets(4));
    final cells = List.generate(4, (i) => tester.getRect(presets.at(i)));
    expect(cells[0].top, cells[1].top);
    expect(cells[2].top, cells[3].top);
    expect(cells[2].top, greaterThan(cells[0].bottom));
    expect(cells.map((r) => r.width).toSet(), hasLength(1));
    String? preview() => tester
        .widget<Text>(find.byKey(const ValueKey('p07-amount-preview')))
        .data;
    expect(preview(), 'Rp50.000');
    await tester.tap(presets.last);
    await tester.pumpAndSettle();
    expect(preview(), 'Rp250.000');
    await tester.enterText(find.byType(TextField), '500');
    await tester.pump();
    expect(preview(), '—');
    await tester.enterText(find.byType(TextField), '43210');
    await tester.pump();
    expect(preview(), 'Rp43.210');
    await tester.tap(find.text('Bulanan'));
    await tester.pumpAndSettle();
    expect(find.text('Bulanan'), findsNWidgets(2));
  });

  testWidgets('DonatePlatformPage validates minimum amount', (tester) async {
    await tester.pumpWidget(wrapPage(const DonatePlatformPage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '1000');
    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('Minimal dukungan'), findsOneWidget);
  });

  testWidgets('ledger photo aligns with the full text column', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final item = _sampleOverview().disbursements.last;
    final repo = _FakeTransparencyRepository(
      overview: _sampleOverview(items: [item]),
    );
    for (final width in [390, 320]) {
      tester.view.physicalSize = Size(width.toDouble(), 870);
      tester.platformDispatcher.textScaleFactorTestValue = width == 320
          ? 1.3
          : 1;
      await tester.pumpWidget(wrapPage(TransparencyPage(repository: repo)));
      await tester.pumpAndSettle();
      final photo = tester.getRect(find.image(AssetImage(item.activityPhoto)));
      final info = tester.getRect(
        find
            .ancestor(
              of: find.text(item.category),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(photo.top, info.top);
      expect(photo.bottom, info.bottom);
      expect(photo.width, greaterThan(60));
    }
  });

  testWidgets(
    'narrow ledger keeps filters in one row and last chip reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = _FakeTransparencyRepository(overview: _sampleOverview());
      await tester.pumpWidget(wrapPage(TransparencyPage(repository: repo)));
      await tester.pumpAndSettle();
      final chips = find.byType(ChoiceChip);
      expect(tester.getCenter(chips.first).dy, tester.getCenter(chips.last).dy);
      await tester.drag(chips.first, const Offset(-200, 0));
      await tester.pumpAndSettle();
      await tester.tap(chips.last);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(chips.last).selected, isTrue);
      expect(tester.getRect(chips.last).right, lessThanOrEqualTo(320));
      expect(find.text('Total dari 1 penyaluran'), findsOneWidget);
    },
  );

  setUpAll(() async {
    final loader = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'));
    await loader.load();
  });

  testWidgets('no overflow on 320px phone with 1.3x font scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = _FakeTransparencyRepository(overview: _sampleOverview());
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final router = GoRouter(
      initialLocation: Routes.transparency,
      routes: [
        GoRoute(
          path: Routes.transparency,
          builder: (_, _) =>
              TransparencyPage(repository: repo, showFundTabs: true),
        ),
        GoRoute(
          path: Routes.disbursement,
          builder: DisbursementDetailPage.fromRoute,
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    for (final title in [
      'Patroli dan penjagaan sarang',
      'Peralatan penandaan',
    ]) {
      final card = find.text(title);
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.byType(DisbursementDetailPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
    for (final title in ['Kantong A', 'Kantong B']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(
      wrapPage(const DonatePlatformPage(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('donate-platform-submit'));
    await tester.scrollUntilVisible(
      submit,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Minimum Rp10,000'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Thank you!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail keeps amount intact at 2x text in English', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 640), const Size(640, 360)]) {
      tester.view.physicalSize = size;
      for (final item in _sampleOverview().disbursements) {
        await tester.pumpWidget(
          wrapPage(
            DisbursementDetailPage(id: item.id, item: item),
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final amount = find.text(
          item.isDisbursed ? 'Rp6,000,000' : 'Rp3,000,000',
        );
        expect(amount, findsOneWidget);
        expect(
          find.ancestor(of: amount, matching: find.byType(FittedBox)),
          findsWidgets,
        );
        expect(find.text('View Project').hitTestable(), findsOneWidget);
      }
    }
  });

  testWidgets('empty filtered list offers one-tap reset to All', (
    tester,
  ) async {
    final onlyDisbursed = _sampleOverview(
      items: [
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
      ],
    );
    final repo = _FakeTransparencyRepository(overview: onlyDisbursed);
    await tester.pumpWidget(wrapPage(TransparencyPage(repository: repo)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Menunggu'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tidak ada penyaluran dengan status ini.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Semua').last);
    await tester.pumpAndSettle();
    expect(find.text('Patroli dan penjagaan sarang'), findsOneWidget);
  });
}
