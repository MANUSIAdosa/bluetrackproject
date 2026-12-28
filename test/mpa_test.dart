import 'dart:convert';

import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/mpa/data/mpa_repository.dart';
import 'package:blue_track/features/mpa/domain/marine_protected_area.dart';
import 'package:blue_track/features/mpa/presentation/mpa_page.dart';
import 'package:blue_track/shared/widgets/error_state.dart';
import 'package:blue_track/shared/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements MpaRepository {
  _Repository(this.data);
  final List<MarineProtectedArea> data;
  bool fail = false;

  @override
  Future<List<MarineProtectedArea>> load({String language = 'id'}) async {
    if (fail) throw StateError('Unavailable');
    return data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<MarineProtectedArea> areas;
  setUpAll(() async {
    areas = await MockMpaRepository().load();
  });

  test('six distinct areas reference existing projects', () async {
    final projects = jsonDecode(
      await rootBundle.loadString('assets/mock/projects.json'),
    ) as List;
    final ids = projects.map((project) => project['id']).toSet();
    expect(areas, hasLength(6));
    expect(areas.map((area) => area.id).toSet(), hasLength(6));
    for (final area in areas) {
      expect(area.projectIds, isNotEmpty);
      expect(area.projectIds.every(ids.contains), isTrue);
    }
    expect(MpaResults(areas).totalKm2, 600);
  });

  test('region, zone and ecosystem intersect without double counting', () {
    expect(MpaResults(areas, query: '  sULawesi ').totalKm2, 305.5);
    expect(
      MpaResults(
        areas,
        query: 'teluk',
        zone: 'core',
        ecosystem: 'lamun',
      ).totalKm2,
      125.5,
    );
    expect(MpaResults(areas, zone: 'limited', ecosystem: 'lamun').totalKm2, 0);
  });

  Future<void> showPage(
    WidgetTester tester,
    _Repository repository, {
    double scale = 1,
    String locale = 'id',
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mpaRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: const MpaPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('debounced search, both filters, empty state and reset', (
    tester,
  ) async {
    await showPage(tester, _Repository(areas));
    await tester.enterText(find.byType(TextField), 'Teluk');
    await tester.pump(const Duration(milliseconds: 299));
    expect(find.text('6 kawasan · total 600 km²'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('2 kawasan · total 305,5 km²'), findsOneWidget);
    await tester.tap(find.text('Inti'));
    await tester.pumpAndSettle();
    expect(find.text('1 kawasan · total 125,5 km²'), findsOneWidget);
    await tester.tap(find.text('Mangrove').first);
    await tester.pumpAndSettle();
    expect(find.text('Kawasan tidak ditemukan'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0 kawasan · total 0 km²'), findsOneWidget);
    await tester.dragFrom(const Offset(180, 680), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atur ulang'));
    await tester.pumpAndSettle();
    expect(find.text('6 kawasan · total 600 km²'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  for (final locale in ['id', 'en']) {
    testWidgets('offline at 360dp and 200% text in $locale', (tester) async {
      OfflineController.instance.setOffline(true);
      addTearDown(() => OfflineController.instance.setOffline(false));
      await showPage(tester, _Repository(areas), scale: 2, locale: locale);
      expect(find.byType(OfflineBanner), findsOneWidget);
      await tester.ensureVisible(find.text('Teluk Seroja'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('retry reloads the repository', (tester) async {
    final repository = _Repository(areas)..fail = true;
    await showPage(tester, repository);
    expect(find.byType(ErrorState), findsOneWidget);
    repository.fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Teluk Nila'), findsOneWidget);
  });

  test('index thresholds and filtered averages', () {
    expect([49, 50, 69, 70].map(healthBand), [
      'risk',
      'watch',
      'watch',
      'healthy',
    ]);
    expect(MpaResults(areas).average, 60);
    expect(MpaResults(areas, query: 'Teluk').average, 61.5);
    expect(MpaResults(areas, query: 'xxxx').average, isNull);
  });
  testWidgets('ordering and details retain the filtered list', (tester) async {
    await showPage(tester, _Repository(areas));
    await tester.enterText(find.byType(TextField), 'Teluk');
    await tester.pumpAndSettle(const Duration(milliseconds: 350));
    await tester.ensureVisible(find.text('Terumbu Karang').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terumbu Karang').first);
    await tester.pumpAndSettle();
    expect(find.text('61,5/100'), findsOneWidget);
    await tester.tap(find.text('Indeks tertinggi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indeks terendah'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Teluk Seroja')).dy,
      lessThan(tester.getTopLeft(find.text('Teluk Nila')).dy),
    );
    await tester.ensureVisible(find.text('Teluk Seroja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teluk Seroja'));
    // The project skeleton animates independently of the sheet transition.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Penangkapan berlebih'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Indeks terendah'), findsOneWidget);
    await tester.dragFrom(const Offset(180, 670), const Offset(0, -250));
    await tester.pumpAndSettle();
    final offset = tester.getTopLeft(find.text('Teluk Seroja'));
    for (final gesture in [false, true]) {
      await tester.tap(find.text('Teluk Seroja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byTooltip('Tutup'), findsOneWidget);
      if (gesture) {
        await tester.flingFrom(
          const Offset(150, 110),
          const Offset(0, 650),
          1800,
        );
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byTooltip('Tutup'), findsNothing);
      expect(tester.getTopLeft(find.text('Teluk Seroja')), offset);
    }
    await tester.ensureVisible(find.text('Indeks terendah'));
    await tester.tap(find.text('Indeks terendah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nama A-Z'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Teluk Nila')).dy,
      lessThan(tester.getTopLeft(find.text('Teluk Seroja')).dy),
    );
    expect(find.text('2 kawasan · total 305,5 km²'), findsOneWidget);
  });
}
