import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:blue_track/core/router/app_router.dart';
import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/features/restoration/data/restoration_repository.dart';
import 'package:blue_track/features/restoration/domain/restoration_program.dart';
import 'package:blue_track/shared/widgets/zoomable_photo_viewer.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blue_track/app/app.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:go_router/go_router.dart';
import 'package:blue_track/features/restoration/presentation/restoration_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('restores');
  setUpAll(() async {
    Hive.init(dir.path);
    await (FontLoader(
      'PlusJakartaSans',
    )..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'))).load();
    SharedPreferences.setMockInitialValues({});
  });
  tearDownAll(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });
  test('Programs have twelve months, valid projects and independent survival rates', () async {
    final programs = await MockRestorationRepository().load();
    expect(programs.map((p) => p.progress), [.72, .65, .52]);
    expect(programs.map((p) => p.survivalRate), [87, 81, 76]);
    final ids = (jsonDecode(
      await rootBundle.loadString('assets/mock/projects.json'),
    ) as List).map((p) => p['id']);
    for (final p in programs) {
      expect(p.projectIds.every(ids.contains), isTrue);
      expect(p.conditionSeries, hasLength(12));
      expect(p.milestones.length, lessThanOrEqualTo(5));
    }
  });
  test('Zero and absent targets have no progress', () async {
    final row = (jsonDecode(
      await rootBundle.loadString('assets/mock/restoration.json'),
    ) as List).first;
    for (final target in [null, 0]) {
      row['target'] = target;
      expect(RestorationProgram.fromJson(row).progress, isNull);
    }
  });
  testWidgets(
    'Explore opens matching charts, local gallery, checks and help destinations',
    (t) async {
      rootBundle.clear();
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(() => OfflineController.instance.setOffline(false));
      await t.pumpWidget(
        const ProviderScope(child: BlueTrackApp(onboardingDone: true)),
      );
      Future<void> wait() async {
        for (int i = 0; i < 7; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
      }

      Future<void> tap(String s) async {
        final f = find.text(s).last;
        await t.ensureVisible(f);
        await wait();
        await t.tap(f);
        await wait();
      }

      await wait();
      final entry = find.text('Restorasi Ekosistem');
      await t.scrollUntilVisible(
        entry,
        250,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('explore.projectList')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await Scrollable.ensureVisible(t.element(entry), alignment: .45);
      await wait();
      await tap('Restorasi Ekosistem');
      await wait();
      final router = GoRouter.of(t.element(find.byType(RestorationPage)));
      void route(String path) => expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        path,
      );
      Future<void> bottom() async {
        await t.dragFrom(const Offset(174, 709), const Offset(0, -1500));
        await wait();
      }

      Future<void> back() async {
        await t.binding.handlePopRoute();
        await wait();
      }

      await back();
      await tap('Kawasan Konservasi Laut');
      route('/mpa');
      await tap('Teluk Nila');
      await tap('Pemulihan Karang Bunaken');
      route('/project/p09');
      await back();
      await tap('Teluk Nila');
      expect(
        t.getSize(find.widgetWithText(FilledButton, 'Lapor temuan')).height,
        52,
      );
      await tap('Lapor temuan');
      route('/report');
      await back();
      await back();
      await tap('Restorasi Ekosistem');
      await bottom();
      await wait();
      for (final (i, name) in ['Mangrove', 'Terumbu karang', 'Lamun'].indexed) {
        await tap(name);
        final points = t
            .widget<LineChart>(find.byType(LineChart))
            .data
            .lineBarsData
            .single
            .spots;
        expect(points.length, 12);
        expect(points.last.y, [61, 45, 38][i]);
        await bottom();
        await wait();
        if (i == 2) {
          expect(find.text('Program belum diverifikasi'), findsOneWidget);
        }
        if (i != 2) {
          await tap('Ilustrasi · $name');
          expect(find.byType(ZoomablePhotoViewer), findsOneWidget);
          expect(find.text('1 / 1'), findsOneWidget);
          await wait();
          await back();
        }
        if (i == 0) {
          await tap('Terverifikasi');
          expect(find.text('Verifikasi program'), findsOneWidget);
          await wait();
          await back();
        }
        if (i == 1) {
          await tap('Pemulihan Terumbu Karang Pulau Pramuka');
          route('/project/p02');
          await wait();
          await back();
        } else {
          await tap('Tutup');
        }
      }
      await bottom();
      await tap('Lapor temuan');
      route('/report');
      await wait();
      await back();
      await bottom();
      await tap('Ikut aksi');
      route('/actions');
      await wait();
      router.push('/restoration');
      await wait();
      await bottom();
      await tap('Dukung proyek');
      route('/explore');
      await wait();
      router.push('/restoration');
      await wait();
      OfflineController.instance.setOffline(true);
      await wait();
      await tap('Mangrove');
      await bottom();
      await wait();
      await back();
      OfflineController.instance.setOffline(false);
      await wait();
      t.platformDispatcher.textScaleFactorTestValue = 2;
      await wait();
      await tap('Mangrove');
      await bottom();
      await bottom();
      await wait();
      await bottom();
      await wait();
    },
  );

  testWidgets(
    'Photo slots open at the chosen index and missing project IDs yield no links',
    (t) async {
      rootBundle.clear();
      final row = (jsonDecode(
        await rootBundle.loadString('assets/mock/restoration.json'),
      ) as List).first;
      // Same asset in both slots to test indexing without claiming a site comparison.
      row['beforePhoto'] = row['afterPhoto'] =
          'assets/images/interests/mangrove.jpg';
      row['projectIds'] = ['unknown'];
      final router = createRouter(onboardingDone: true);
      addTearDown(router.dispose);
      router.go('/restoration');
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            programsProvider.overrideWith(
              (_) async => [RestorationProgram.fromJson(row)],
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Mangrove'));
      await t.pumpAndSettle();
      for (final (i, label) in ['Sebelum', 'Sesudah'].indexed) {
        final photo = find.text('$label · Mangrove');
        await t.dragFrom(const Offset(180, 490), const Offset(0, -680));
        await t.pumpAndSettle();
        await t.ensureVisible(photo);
        await t.pumpAndSettle();
        await t.tap(photo);
        await t.pumpAndSettle();
        expect(find.text('${i + 1} / 2'), findsOneWidget);
        await t.tap(find.byTooltip('Tutup'));
        await t.pumpAndSettle();
        expect(find.text('Dokumentasi lokasi'), findsOneWidget);
      }
      expect(find.text('Belum ada proyek terkait'), findsOneWidget);
    },
  );
}
