import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blue_track/app/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('project_gallery');
  setUpAll(() async {
    Hive.init(dir.path);
    SharedPreferences.setMockInitialValues({});
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader(
      'PlusJakartaSans',
    )..addFont(rootBundle.load('assets/fonts/PlusJakartaSans.ttf'))).load();
  });
  tearDownAll(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });
  testWidgets(
    'Related projects show contrasting 48dp gallery controls at 200% with and without a cover',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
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
      final entry = find.text('Kawasan Konservasi Laut');
      await Scrollable.ensureVisible(t.element(entry), alignment: .45);
      await wait();
      Future<void> back() async {
        await t.binding.handlePopRoute();
        await wait();
      }

      for (final (menu, area, title) in [
        ('Kawasan Konservasi Laut', 'Teluk Nila', 'Pemulihan Karang Bunaken'),
        (
          'Restorasi Ekosistem',
          'Terumbu karang',
          'Pemulihan Terumbu Karang Pulau Pramuka',
        ),
      ]) {
        await tap(menu);
        await tap(area);
        await tap(title);
        expect(
          find.byWidgetPredicate((w) => w is Image && w.semanticLabel == title),
          findsOneWidget,
        );
        t.platformDispatcher.textScaleFactorTestValue = 2;
        await wait();
        void checkControls() {
          for (final icon in [Icons.arrow_back, Icons.bookmark_outline]) {
            final f = find
                .ancestor(
                  of: find.byIcon(icon),
                  matching: find.byType(IconButton),
                )
                .first;
            expect(t.getSize(f), const Size.square(48));
            final button = t.widget<IconButton>(f);
            expect(button.tooltip, isNotEmpty);
            final bg = button.style!.backgroundColor!.resolve({})!;
            final glyph = find.byIcon(icon).first;
            final fg =
                t.widget<Icon>(glyph).color ??
                IconTheme.of(t.element(glyph)).color!;
            expect(
              (bg.computeLuminance() + .05) / (fg.computeLuminance() + .05),
              greaterThan(4.5),
            );
          }
        }

        checkControls();
        await t.dragFrom(const Offset(270, 140), const Offset(-250, 0));
        await wait();
        expect(find.text('Gambar tidak tersedia'), findsOneWidget);
        checkControls();
        t.platformDispatcher.textScaleFactorTestValue = 1;
        await wait();
        await t.tap(find.byIcon(Icons.arrow_back).first);
        await wait();
        await back();
      }
    },
  );
}
