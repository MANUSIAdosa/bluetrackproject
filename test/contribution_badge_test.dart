import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/impact/domain/badge_rules.dart';
import 'package:blue_track/shared/widgets/contribution_badge.dart';
import 'package:blue_track/shared/widgets/progress_bar.dart';

const _names = ['Pelapor Pertama', '5 Laporan', 'Peserta Aksi'];
const _requirements = [
  'Kirim minimal 1 laporan',
  'Kirim 5 laporan',
  'Ikuti minimal 1 aksi',
];
const _icons = [
  Icons.flag_outlined,
  Icons.assignment_turned_in_outlined,
  Icons.groups_2_outlined,
];

ContributionBadge _badge({
  required int reports,
  required int actions,
  required int index,
}) {
  final badge = contributionBadgeRules(
    reports: reports,
    actions: actions,
  )[index];
  return ContributionBadge(
    key: const ValueKey('contribution-badge-tap-target'),
    name: _names[index],
    icon: _icons[index],
    unlocked: badge.unlocked,
    current: badge.current,
    target: badge.target,
    requirement: _requirements[index],
    openLabel: 'Terbuka',
    lockedLabel: 'Terkunci',
  );
}

Widget _app({required Widget home}) => MaterialApp(
  theme: buildAppTheme(),
  locale: const Locale('id'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Widget harness({
  required int reports,
  required int actions,
  required int index,
}) => _app(
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: _badge(reports: reports, actions: actions, index: index),
    ),
  ),
);

void main() {
  testWidgets('unlocked badge shows status and opens details with close', (
    tester,
  ) async {
    await tester.pumpWidget(harness(reports: 1, actions: 0, index: 0));
    await tester.pumpAndSettle();

    expect(find.text('Pelapor Pertama'), findsOneWidget);
    expect(find.text('Kirim minimal 1 laporan'), findsOneWidget);
    expect(find.text('Terbuka'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byType(ProgressBar), findsNothing);

    final semantics = tester.getSemantics(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    expect(
      semantics.label,
      contains('Pelapor Pertama, Terbuka, Kirim minimal 1 laporan'),
    );

    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(find.text('Detail Lencana'), findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Pelapor Pertama')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Kirim minimal 1 laporan'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Terbuka')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('1 dari 1 · 100%')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.flag_outlined), findsNWidgets(2));

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Lencana'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Pelapor Pertama'), findsOneWidget);
  });

  testWidgets('locked five-report badge shows progress and opens detail', (
    tester,
  ) async {
    await tester.pumpWidget(harness(reports: 3, actions: 0, index: 1));
    await tester.pumpAndSettle();

    expect(find.text('5 Laporan'), findsOneWidget);
    expect(find.text('Kirim 5 laporan'), findsOneWidget);
    expect(find.text('Terkunci'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
    expect(find.text('3 dari 5 · 60%'), findsOneWidget);
    expect(find.byType(ProgressBar), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

    final semantics = tester.getSemantics(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    expect(
      semantics.label,
      contains('5 Laporan, Terkunci, Kirim 5 laporan, 3 dari 5 · 60%'),
    );

    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detail Lencana'), findsOneWidget);
    expect(find.text('3 dari 5 · 60%'), findsNWidgets(2));
    expect(find.byType(ProgressBar), findsNWidgets(2));

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Lencana'), findsNothing);
    expect(find.text('3 dari 5 · 60%'), findsOneWidget);
    expect(find.byType(ProgressBar), findsOneWidget);
  });

  testWidgets('locked action badge shows zero progress', (tester) async {
    await tester.pumpWidget(harness(reports: 3, actions: 0, index: 2));
    await tester.pumpAndSettle();

    expect(find.text('Peserta Aksi'), findsOneWidget);
    expect(find.text('Ikuti minimal 1 aksi'), findsOneWidget);
    expect(find.text('Terkunci'), findsOneWidget);
    expect(find.text('0 dari 1 · 0%'), findsOneWidget);
    expect(find.byType(ProgressBar), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detail Lencana'), findsOneWidget);
    expect(find.text('0 dari 1 · 0%'), findsNWidgets(2));
    expect(find.byType(ProgressBar), findsNWidgets(2));
  });

  testWidgets('badge list fits narrow viewport at large text without truncation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final width in [320.0, 360.0]) {
      tester.view.physicalSize = Size(width, 700);
      await tester.pumpWidget(
        _app(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 700),
              textScaler: const TextScaler.linear(2),
            ),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (var index = 0; index < 3; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: index < 2 ? 8 : 0,
                      ),
                      child: _badge(
                        reports: 3,
                        actions: 0,
                        index: index,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        expect(text.data?.contains('\u2026'), isNot(isTrue));
      }

      await tester.scrollUntilVisible(find.text('Peserta Aksi'), 120);
      await tester.pumpAndSettle();
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      )) {
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: 'truncated text: "${paragraph.text.toPlainText()}"',
        );
      }
      expect(find.text('Kirim 5 laporan'), findsOneWidget);
      expect(find.text('Ikuti minimal 1 aksi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
