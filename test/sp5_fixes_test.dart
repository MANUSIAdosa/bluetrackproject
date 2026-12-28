import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/mpa/presentation/mpa_page.dart';
import 'package:blue_track/features/shell/app_shell.dart';
import 'package:blue_track/features/restoration/domain/restoration_program.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The real font: the default test font is far wider than the app's.
  setUpAll(() async {
    await (FontLoader(
      'PlusJakartaSans',
    )..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'))).load();
  });

  RestorationStep step(String date, {bool done = false}) =>
      RestorationStep.fromJson({
        'date': date,
        'id': 'Evaluasi',
        'en': 'Review',
        'done': done,
      });

  test('a past unfinished step is overdue, not done', () {
    final now = DateTime(2026, 12, 24, 13);
    expect(step('2026-12-10').statusAt(now), StepStatus.overdue);
    expect(step('2026-12-24').statusAt(now), StepStatus.scheduled);
    expect(step('2026-12-31').statusAt(now), StepStatus.scheduled);
    expect(step('2026-12-10', done: true).statusAt(now), StepStatus.done);
  });

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the average index shows at most one decimal', (tester) async {
    await show(tester, const MpaPage());
    await tester.tap(find.text('Mangrove').first);
    await tester.pumpAndSettle();
    expect(find.text('52,7/100'), findsOneWidget);
  });

  testWidgets('navigation labels stay on one line at 200% text', (
    tester,
  ) async {
    await show(
      tester,
      Scaffold(
        bottomNavigationBar: AppBottomNavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
      scale: 2,
    );
    final short = tester.getSize(find.text('Aksi').first).height;
    expect(tester.getSize(find.text('Dampakku').first).height, short);
  });
}
