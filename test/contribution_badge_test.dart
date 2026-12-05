import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/impact/domain/badge_rules.dart';
import 'package:blue_track/shared/widgets/contribution_badge.dart';
import 'package:blue_track/shared/widgets/progress_bar.dart';

Widget harness({
  required int reports,
  required int actions,
  required int index,
}) {
  final badge = contributionBadgeRules(
    reports: reports,
    actions: actions,
  )[index];
  const names = ['Pelapor Pertama', '5 Laporan', 'Peserta Aksi'];
  const requirements = [
    'Kirim minimal 1 laporan',
    'Kirim 5 laporan',
    'Ikuti minimal 1 aksi',
  ];
  const icons = [
    Icons.flag_outlined,
    Icons.assignment_turned_in_outlined,
    Icons.groups_2_outlined,
  ];
  return MaterialApp(
    theme: buildAppTheme(),
    locale: const Locale('en'),
    localizationsDelegates: const [AppLocalizations.delegate],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 94,
          child: Builder(
            builder: (context) => ContributionBadge(
              key: const ValueKey('contribution-badge-tap-target'),
              name: names[index],
              icon: icons[index],
              unlocked: badge.unlocked,
              current: badge.current,
              target: badge.target,
              requirement: requirements[index],
              openLabel: 'Terbuka',
              lockedLabel: 'Terkunci',
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('unlocked badge opens details with complete progress', (
    tester,
  ) async {
    await tester.pumpWidget(harness(reports: 1, actions: 0, index: 0));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kirim minimal 1 laporan'), findsOneWidget);
    expect(find.text('Terbuka'), findsOneWidget);
    expect(find.text('1 of 1 · 100%'), findsOneWidget);
    expect(find.byIcon(Icons.flag_outlined), findsNWidgets(2));
  });

  testWidgets('locked five-report badge shows progress and semantics', (
    tester,
  ) async {
    await tester.pumpWidget(harness(reports: 3, actions: 0, index: 1));
    await tester.pumpAndSettle();
    expect(find.text('3/5'), findsOneWidget);
    expect(find.byType(ProgressBar), findsOneWidget);
    final semantics = tester.getSemantics(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    expect(semantics.label, contains('5 Laporan, Terkunci, 3 dari 5'));
    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 of 5 · 60%'), findsOneWidget);
  });

  testWidgets('locked action badge shows zero progress', (tester) async {
    await tester.pumpWidget(harness(reports: 3, actions: 0, index: 2));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('contribution-badge-tap-target')),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 · 0%'), findsOneWidget);
  });

  testWidgets('badge fits narrow viewport at increased text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(child: harness(reports: 3, actions: 0, index: i)),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
