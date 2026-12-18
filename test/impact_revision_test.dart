import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/impact/data/impact_mock_config.dart';
import 'package:blue_track/features/impact/data/impact_repository.dart';
import 'package:blue_track/features/impact/domain/impact_overview.dart';
import 'package:blue_track/features/impact/presentation/impact_page.dart';
import 'package:blue_track/shared/widgets/contribution_badge.dart';
import 'package:blue_track/shared/widgets/empty_state.dart';
import 'package:blue_track/shared/widgets/error_state.dart';
import 'package:blue_track/shared/widgets/login_prompt_card.dart';
import 'package:blue_track/shared/widgets/progress_bar.dart';
import 'package:blue_track/shared/widgets/skeleton.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _captureKey = ValueKey('impact-revision-capture');
final _evidenceDirectory = Platform.environment['BLUETRACK_EVIDENCE_DIR'];

Future<void> _capture(WidgetTester tester, String fileName) async {
  final directory = _evidenceDirectory;
  if (directory == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output = File('$directory/$fileName.png');
      await output.parent.create(recursive: true);
      await output.writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

Future<void> _openPage(
  WidgetTester tester, {
  ImpactMockProfile profile = ImpactMockProfile.full,
  ImpactRepository? repositoryOverride,
  double width = 390,
  double textScale = 1,
  Locale locale = const Locale('id'),
  bool signedIn = true,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 840);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(() => AuthController.instance.setSignedIn(false));
  AuthController.instance.setSignedIn(signedIn);
  late ImpactRepository repo;
  if (repositoryOverride != null) {
    repo = repositoryOverride;
  } else {
    final repository = MockImpactRepository(profile: profile);
    final overview = await tester.runAsync(repository.getOverview);
    repo = _LoadedRepository(overview!);
  }
  await tester.pumpWidget(
    ProviderScope(
      child: RepaintBoundary(
        key: _captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: ImpactPage(key: UniqueKey(), repository: repo),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

class _LoadedRepository implements ImpactRepository {
  const _LoadedRepository(this.overview);
  final ImpactOverview overview;

  @override
  Future<ImpactOverview> getOverview() async => overview;
}

class _PendingRepository implements ImpactRepository {
  _PendingRepository(this.completer);
  final Completer<ImpactOverview> completer;

  @override
  Future<ImpactOverview> getOverview() => completer.future;
}

class _FailingRepository implements ImpactRepository {
  const _FailingRepository(this.succeedOnRetry);
  final ImpactOverview succeedOnRetry;
  static int calls = 0;

  @override
  Future<ImpactOverview> getOverview() async {
    calls++;
    if (calls == 1) throw StateError('network failed');
    return succeedOnRetry;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    if (_evidenceDirectory != null) {
      final loader = FontLoader('PlusJakartaSans')
        ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'));
      await loader.load();
      final material = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await material.load();
    }
  });

  testWidgets('impact hierarchy and range control use real mock data', (
    tester,
  ) async {
    await _openPage(tester);

    // Default 6-month window: Mei 2026 – Okt 2026
    expect(find.text('6 bulan terakhir · Mei 2026 – Okt 2026'), findsOneWidget);
    expect(find.text('142,8 kg'), findsOneWidget);
    expect(find.text('27'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('Rp1.300.000'), findsOneWidget);
    await _capture(tester, '01-ringkasan');

    final slider = find.byType(Slider);
    await tester.scrollUntilVisible(slider, 220);
    await tester.ensureVisible(find.text('Kontribusi per Bulan'));
    await tester.pumpAndSettle();

    // Slider disables the overlapping value bubble.
    final sliderWidget = tester.widget<Slider>(slider);
    expect(sliderWidget.label, isNull);
    final sliderTheme = SliderTheme.of(tester.element(slider));
    expect(sliderTheme.showValueIndicator, ShowValueIndicator.never);

    final initialChart = tester.widget<BarChart>(find.byType(BarChart)).data;
    expect(initialChart.barGroups, hasLength(6));
    expect(initialChart.maxY, 12.0);
    expect(find.text('6 bulan terakhir'), findsOneWidget);
    expect(find.text('Mei 2026 – Okt 2026'), findsOneWidget);
    expect(find.text('46 kontribusi'), findsOneWidget);
    expect(find.text('7,7 / bulan'), findsOneWidget);
    expect(find.text('Okt 2026 (12)'), findsOneWidget);
    await _capture(tester, '02-grafik-6-bulan');

    // Slide to 3 months: Agu 2026 – Okt 2026
    await tester.tapAt(
      tester.getTopLeft(slider) + Offset(8, tester.getSize(slider).height / 2),
    );
    await tester.pumpAndSettle();
    final threeChart = tester.widget<BarChart>(find.byType(BarChart)).data;
    expect(threeChart.barGroups, hasLength(3));
    expect(threeChart.maxY, 12.0);
    expect(find.text('3 bulan terakhir'), findsOneWidget);
    expect(find.text('Agu 2026 – Okt 2026'), findsOneWidget);
    expect(find.text('27 kontribusi'), findsOneWidget);
    expect(find.text('9 / bulan'), findsOneWidget);
    expect(find.text('Okt 2026 (12)'), findsOneWidget);
    await _capture(tester, '03-grafik-3-bulan');

    // Verify summary cards above the chart updated to the exact 3-month range.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('impact-hero-waste-card')),
      -220,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('impact-supporting-summary-card')),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 bulan terakhir · Agu 2026 – Okt 2026'), findsOneWidget);
    expect(find.text('93,8 kg'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Rp900.000'), findsOneWidget);

    await tester.scrollUntilVisible(slider, 220);
    await tester.pumpAndSettle();

    // Slide to 12 months (longest range): matches repository totals
    await tester.tapAt(
      tester.getCenter(slider) +
          Offset(tester.getSize(slider).width / 2 - 8, 0),
    );
    await tester.pumpAndSettle();
    final twelveChart = tester.widget<BarChart>(find.byType(BarChart)).data;
    expect(twelveChart.barGroups, hasLength(12));
    expect(twelveChart.maxY, 12.0);
    expect(find.text('12 bulan terakhir'), findsOneWidget);
    expect(find.text('Nov 2025 – Okt 2026'), findsOneWidget);
    expect(find.text('65 kontribusi'), findsOneWidget);
    expect(find.text('5,4 / bulan'), findsOneWidget);
    expect(find.text('Okt 2026 (12)'), findsOneWidget);
    await _capture(tester, '04-grafik-12-bulan');

    // Verify summary cards above the chart match the full 12-month totals.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('impact-hero-waste-card')),
      -220,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('impact-supporting-summary-card')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('12 bulan terakhir · Nov 2025 – Okt 2026'),
      findsOneWidget,
    );
    expect(find.text('191 kg'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('Rp1.850.000'), findsOneWidget);

    final badges = find.text('Lencana Saya');
    await tester.scrollUntilVisible(badges, 200);
    await tester.ensureVisible(badges);
    await tester.pumpAndSettle();
    expect(find.text('3 dari 3 jenis lencana terbuka'), findsOneWidget);
    await _capture(tester, '10-lencana-profil-penuh');

    final goal = find.text('Target Bulan Ini');
    await tester.scrollUntilVisible(goal, -200);
    expect(goal, findsOneWidget);
    expect(find.text('12 dari 15 kontribusi'), findsOneWidget);

    final month = find.text('Oktober 2026').last;
    await tester.scrollUntilVisible(find.text('Riwayat Kontribusi'), 270);
    await tester.ensureVisible(find.text('Riwayat Kontribusi'));
    await tester.pumpAndSettle();
    await _capture(tester, '05-riwayat');
    await tester.tap(month);
    await tester.pumpAndSettle();
    expect(find.text('Rincian bulan'), findsOneWidget);
    await _capture(tester, '06-rincian-bulan');
    await tester.tapAt(const Offset(25, 100));
    await tester.pumpAndSettle();
    final more = find.text('Muat lebih banyak');
    await tester.scrollUntilVisible(more, 230);
    await tester.tap(more);
    await tester.pumpAndSettle();
    final oldest = find.text('November 2025');
    await tester.scrollUntilVisible(oldest, 230);
    expect(oldest, findsOneWidget);
    await tester.ensureVisible(oldest);
    await tester.pumpAndSettle();
    expect(oldest.hitTestable(), findsOneWidget);
    await _capture(tester, '11-riwayat-lengkap');
    expect(tester.takeException(), isNull);
  });

  testWidgets('summary and chart summary update together across ranges', (
    tester,
  ) async {
    await _openPage(tester);

    // Hero card is visibly highlighted and distinct from supporting group.
    final heroCard = tester.widget<Card>(
      find.byKey(const ValueKey('impact-hero-waste-card')),
    );
    final supportingCard = tester.widget<Card>(
      find.byKey(const ValueKey('impact-supporting-summary-card')),
    );
    expect(heroCard.color, isNot(equals(supportingCard.color)));

    // Badges stay profile-wide even when inspecting a 3-month range.
    final slider = find.byType(Slider);
    await tester.scrollUntilVisible(slider, 220);
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getTopLeft(slider) + Offset(8, tester.getSize(slider).height / 2),
    );
    await tester.pumpAndSettle();

    expect(find.text('27 kontribusi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('impact-hero-waste-card')),
      -220,
    );
    expect(find.text('93,8 kg'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Lencana Saya'), 220);
    expect(find.text('3 dari 3 jenis lencana terbuka'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('badge list exposes all types and opens the selected detail', (
    tester,
  ) async {
    await _openPage(tester, profile: ImpactMockProfile.partial);
    final heading = find.text('Lencana Saya');
    await tester.scrollUntilVisible(heading, 270);
    await tester.ensureVisible(heading);
    await tester.pumpAndSettle();
    expect(find.text('1 dari 3 jenis lencana terbuka'), findsOneWidget);
    await _capture(tester, '07-daftar-lencana');

    Future<void> expectBadgeRow({
      required String name,
      required String requirement,
      required bool unlocked,
      String? progress,
    }) async {
      await tester.scrollUntilVisible(find.text(name), 180);
      await tester.pumpAndSettle();
      final row = find.ancestor(
        of: find.text(name),
        matching: find.byType(ContributionBadge),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(requirement)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text(unlocked ? 'Terbuka' : 'Terkunci'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byIcon(
            unlocked ? Icons.check_circle_outline : Icons.lock_outline,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byIcon(
            unlocked ? Icons.lock_outline : Icons.check_circle_outline,
          ),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
      if (progress == null) {
        expect(
          find.descendant(of: row, matching: find.byType(ProgressBar)),
          findsNothing,
        );
      } else {
        expect(
          find.descendant(of: row, matching: find.text(progress)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.byType(ProgressBar)),
          findsOneWidget,
        );
      }
    }

    await expectBadgeRow(
      name: 'Pelapor Pertama',
      requirement: 'Kirim minimal 1 laporan',
      unlocked: true,
    );
    await expectBadgeRow(
      name: '5 Laporan',
      requirement: 'Kirim 5 laporan',
      unlocked: false,
      progress: '3 dari 5 · 60%',
    );
    await expectBadgeRow(
      name: 'Peserta Aksi',
      requirement: 'Ikuti minimal 1 aksi',
      unlocked: false,
      progress: '0 dari 1 · 0%',
    );

    await tester.scrollUntilVisible(find.text('5 Laporan'), -180);
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 Laporan'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Detail Lencana'), findsOneWidget);
    expect(find.text('Kirim 5 laporan'), findsNWidgets(2));
    expect(find.text('3 dari 5 · 60%'), findsNWidgets(2));
    await _capture(tester, '08-lencana-terkunci');
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);

    await tester.scrollUntilVisible(find.text('Pelapor Pertama'), -180);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pelapor Pertama'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Detail Lencana'), findsOneWidget);
    expect(find.text('Kirim minimal 1 laporan'), findsNWidgets(2));
    expect(find.text('1 dari 1 · 100%'), findsOneWidget);
    await _capture(tester, '09-lencana-terbuka');
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);

    await tester.scrollUntilVisible(find.text('Peserta Aksi'), 180);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peserta Aksi'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Ikuti minimal 1 aksi'), findsNWidgets(2));
    expect(find.text('0 dari 1 · 0%'), findsNWidgets(2));
    await _capture(tester, '12-lencana-peserta-aksi');
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed out impact offers a login prompt', (tester) async {
    await _openPage(tester, signedIn: false);
    expect(find.byType(LoginPromptCard), findsOneWidget);
    await _capture(tester, '13-ajakan-masuk');
  });

  testWidgets('loading, empty, and error states work cleanly', (tester) async {
    final completer = Completer<ImpactOverview>();
    await _openPage(
      tester,
      repositoryOverride: _PendingRepository(completer),
      settle: false,
    );
    expect(find.byType(Skeleton), findsWidgets);

    const emptyOverview = ImpactOverview(
      summary: ImpactSummary(
        reports: 0,
        actions: 0,
        wasteKg: 0,
        supportAmount: 0,
      ),
      goal: ImpactGoal(month: null, completed: 0, target: 15, progress: 0),
      sixMonths: [],
      twelveMonths: [],
      months: [],
    );
    await _openPage(
      tester,
      repositoryOverride: const _LoadedRepository(emptyOverview),
    );
    expect(find.byType(EmptyState), findsOneWidget);

    final fullOverview = await tester.runAsync(
      () => const MockImpactRepository().getOverview(),
    );
    _FailingRepository.calls = 0;
    await _openPage(
      tester,
      repositoryOverride: _FailingRepository(fullOverview!),
    );
    expect(find.byType(ErrorState), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('142,8 kg'), findsOneWidget);
  });

  testWidgets(
    'impact content fits narrow screens with large text and zero ellipsis',
    (tester) async {
      for (final width in [320.0, 360.0]) {
        await _openPage(
          tester,
          width: width,
          textScale: 2,
          locale: const Locale('en'),
        );

        void expectNoTruncation() {
          final bodyText = find.descendant(
            of: find.byType(ListView),
            matching: find.byType(RichText),
          );
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            bodyText,
          )) {
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: 'truncated text: "${paragraph.text.toPlainText()}"',
            );
          }
        }

        expectNoTruncation();
        await tester.scrollUntilVisible(find.byType(Slider), 260);
        expectNoTruncation();
        await tester.scrollUntilVisible(find.text('Target This Month'), 260);
        expectNoTruncation();
        await tester.scrollUntilVisible(find.text('My Badges'), 260);
        expectNoTruncation();
        await tester.scrollUntilVisible(
          find.text('Contribution History'),
          260,
        );
        expectNoTruncation();
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          if (text.data != null) {
            expect(
              text.data!.contains('\u2026'),
              isFalse,
              reason: 'unexpected ellipsis in "${text.data}"',
            );
          }
        }
        expect(tester.takeException(), isNull);
      }
    },
  );
}
