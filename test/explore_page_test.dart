import 'dart:async';
import 'dart:io';

import 'package:blue_track/core/config/app_config.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/features/explore/data/project_repository.dart';
import 'package:blue_track/features/explore/data/saved_project_store.dart';
import 'package:blue_track/features/explore/domain/project.dart';
import 'package:blue_track/features/explore/presentation/explore_page.dart';
import 'package:blue_track/features/explore/presentation/widgets/explore_header.dart';
import 'package:blue_track/shared/widgets/empty_state.dart';
import 'package:blue_track/shared/widgets/error_state.dart';
import 'package:blue_track/shared/widgets/project_card.dart';
import 'package:blue_track/shared/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_harness.dart';

/// The loading skeleton animates forever, so `pumpAndSettle` would time out
/// instead of failing on an assertion. Pump a fixed number of frames instead.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> pumpExplore(
  WidgetTester tester, {
  required FakeProjectRepository projects,
  FakeFilterRepository? filters,
  double textScale = 1,
  Locale locale = const Locale('id'),
  Size size = const Size(390, 844),
}) async {
  // Phone-sized surface: the fixed header + controls leave the body a
  // realistic amount of height, and card layout only reproduces real overflow
  // at phone width.
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    wrapPage(
      _TextScale(
        scale: textScale,
        child: ExplorePage(
          projectRepository: projects,
          filterRepository: filters ?? FakeFilterRepository(),
        ),
      ),
      locale: locale,
    ),
  );
  await pumpFrames(tester);
}

/// Applies a text scale (an accessibility setting) to the whole page.
class _TextScale extends StatelessWidget {
  const _TextScale({required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child,
  );
}

/// More than two pages of 4, so paging is observable.
FakeProjectRepository manyProjects({int count = 9}) => FakeProjectRepository([
  for (var i = 1; i <= count; i++)
    buildProject(
      id: 'p${i.toString().padLeft(2, '0')}',
      title: 'Pemulihan Terumbu Karang Nomor $i',
    ),
]);

/// The main project list. It has its own key because the category rail is a
/// horizontal [ListView] nested inside it.
Finder projectList() => find.byKey(const ValueKey('explore.projectList'));

/// Cards in the current page. A lazy ListView only mounts what is near the
/// viewport, so read the children the page handed to the list. Cards sit inside
/// a horizontal padding wrapper so the list can bleed other rows to the edges.
int cardCount(WidgetTester tester) {
  final delegate = tester.widget<ListView>(projectList()).childrenDelegate;
  return (delegate as SliverChildListDelegate).children.where((child) {
    final widget = child is Padding ? child.child : child;
    return widget is ProjectCard;
  }).length;
}

/// Scrolls down in small steps, like a finger, until the next page starts
/// loading (its placeholder appears). One huge drag overshoots the list's
/// estimated scroll extent and leaves the position in a ballistic correction,
/// which is not what a real gesture does.
Future<void> scrollToNextPage(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    if (find.byType(Skeleton).evaluate().isNotEmpty) return;
    await tester.drag(projectList(), const Offset(0, -220));
    await tester.pump();
  }
  fail('scrolling to the bottom never started loading the next page');
}

/// Let the pending page load (mock latency) finish.
Future<void> settlePageLoad(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

ScrollPosition listPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: projectList(), matching: find.byType(Scrollable)),
    )
    .position;

/// Back to the very top, ending without overscroll so this gesture does not
/// arm the refresh indicator itself.
Future<void> scrollToTop(WidgetTester tester) async {
  final position = listPosition(tester);
  final gesture = await tester.startGesture(tester.getCenter(projectList()));
  for (var i = 0; i < 40 && position.pixels > 0; i++) {
    // Never step past the top: an overscroll arms the refresh indicator.
    final step = position.pixels < 220 ? position.pixels : 220.0;
    await gesture.moveBy(Offset(0, step));
    await tester.pump();
  }
  await gesture.up();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Pull to refresh from the top of the list.
///
/// The overscroll has to be dragged in steps with a pump in between: a single
/// big `drag` move never arms the RefreshIndicator. Fixed frames afterwards,
/// because the skeleton animates forever.
Future<void> pullToRefresh(WidgetTester tester) async {
  final gesture = await tester.startGesture(tester.getCenter(projectList()));
  for (final step in const [60.0, 120.0, 120.0, 120.0]) {
    await gesture.moveBy(Offset(0, step));
    await tester.pump();
  }
  await gesture.up();
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The category rail is a horizontal list; tests read the widget state instead
/// of relying on an option being mounted in the viewport.
CategorySelector categorySelector(WidgetTester tester) =>
    tester.widget<CategorySelector>(find.byType(CategorySelector));

Finder quickAccessTrigger() =>
    find.byKey(const ValueKey('explore.quickAccess'));

Future<void> tapCategory(WidgetTester tester, String id) async {
  // The rail lives at the top of the list and is disposed once it scrolls
  // away, so a user has to scroll back up before changing category.
  if (find.byType(CategorySelector).evaluate().isEmpty) {
    await scrollToTop(tester);
  }
  var finder = find.byKey(ValueKey('explore.category.$id'));
  if (finder.evaluate().isEmpty) {
    // The rail scrolls horizontally; drag it to reveal the category.
    await tester.drag(find.byType(CategorySelector), const Offset(-1200, 0));
    await tester.pumpAndSettle();
    finder = find.byKey(ValueKey('explore.category.$id'));
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await pumpFrames(tester);
}

/// Opens the real Hive box behind [SavedProjectsController] in a throwaway
/// directory, so every test starts from a known, empty saved-projects state.
Future<void> openSavedProjectsBox() async {
  _hiveDir = await Directory.systemTemp.createTemp('bluetrack_saved');
  Hive.init(_hiveDir.path);
  await Hive.openBox<dynamic>(AppConfig.savedProjectsBox);
  await SavedProjectsController.instance.load();
}

/// Writes the saved-projects state a test needs.
///
/// Hive touches real files, and the `testWidgets` body runs in a fake-async
/// zone where that I/O never completes — so this has to go through
/// [WidgetTester.runAsync].
Future<void> seedSavedProjects(WidgetTester tester, List<String> ids) async {
  await tester.runAsync(() async {
    final box = Hive.box<dynamic>(AppConfig.savedProjectsBox);
    await box.clear();
    await box.putAll({for (final id in ids) id: true});
    await SavedProjectsController.instance.load();
  });
}

/// Monitoring, saved projects and notifications share one overflow menu.
Finder savedScope() => find.byKey(const ValueKey('explore.scope.saved'));

Future<void> openQuickAccess(WidgetTester tester) async {
  await tester.tap(quickAccessTrigger());
  await pumpFrames(tester);
}

Future<void> closeQuickAccess(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await pumpFrames(tester);
}

Future<void> tapSavedScope(WidgetTester tester) async {
  await openQuickAccess(tester);
  expect(savedScope(), findsOneWidget);
  await tester.tap(savedScope());
  await pumpFrames(tester);
}

/// Reads the saved-scope state from the menu's bookmark and check mark, then
/// closes the menu so the page is usable again.
Future<bool> savedScopeIsActive(WidgetTester tester) async {
  await openQuickAccess(tester);
  final active = find
      .descendant(of: savedScope(), matching: find.byIcon(Icons.check))
      .evaluate()
      .isNotEmpty;
  await closeQuickAccess(tester);
  return active;
}

/// Two projects in different categories, so a category chip can separate them.
List<Project> twoCategories() => [
  buildProject(id: 'p01', title: 'Penyu Hijau', category: 'penyu'),
  buildProject(id: 'p02', title: 'Pemulihan Karang Razak', category: 'karang'),
];

/// Temp directory backing the Hive box opened in [openSavedProjectsBox].
late Directory _hiveDir;

void main() {
  setUp(() async {
    // OfflineController is a process-wide singleton: a test that simulates
    // going offline would otherwise make later tests read Hive snapshots from
    // inside a fake-async frame, which never completes.
    OfflineController.instance.setOffline(false);
    // No interest matches the fake projects, so the For You section stays
    // out of the way and card counts are predictable.
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['mamalia_laut'],
    });
    await openSavedProjectsBox();
  });

  tearDown(() async {
    await Hive.close();
    if (_hiveDir.existsSync()) _hiveDir.deleteSync(recursive: true);
  });

  testWidgets('saved preferences update an already open Explore page', (
    tester,
  ) async {
    final projects = FakeProjectRepository([
      buildProject(id: 'p01', category: 'mangrove'),
    ]);
    await pumpExplore(tester, projects: projects);
    expect(find.textContaining('Untuk minatmu'), findsNothing);
    await OnboardingState.saveInterests(['mangrove']);
    await pumpFrames(tester);
    // The deck names itself once; the cards carry the categories.
    expect(find.text('Untuk minatmu'), findsOneWidget);
    expect(find.text('Diurutkan berdasarkan minatmu'), findsNothing);
    expect(projects.callCount, 1);
    await OnboardingState.saveInterests([]);
    await pumpFrames(tester);
    expect(find.textContaining('Untuk minatmu'), findsNothing);
  });

  testWidgets('multi-interest deck keeps a single heading', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['penyu', 'karang'],
    });
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([
        buildProject(id: 'p01', title: 'Penyu Hijau', category: 'penyu'),
        buildProject(id: 'p02', title: 'Karang Sehat', category: 'karang'),
      ]),
    );

    expect(find.text('Untuk minatmu'), findsOneWidget);
    expect(find.textContaining('Penyu · Karang'), findsNothing);
  });

  testWidgets('no-interest-match banner offers an action to edit interests', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['sampah_laut'],
    });
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([
        buildProject(id: 'p01', title: 'Penyu Hijau', category: 'penyu'),
      ]),
    );

    expect(
      find.byKey(const ValueKey('explore.updateInterests')),
      findsOneWidget,
    );
  });

  testWidgets('load failure shows ErrorState instead of endless skeletons', (
    tester,
  ) async {
    final projects = FakeProjectRepository([buildProject()])..shouldFail = true;
    await pumpExplore(tester, projects: projects);

    expect(find.byType(SkeletonCard), findsNothing);
    expect(find.byType(ErrorState), findsOneWidget);
  });

  testWidgets('"Coba lagi" reloads the list after a load failure', (
    tester,
  ) async {
    final projects = FakeProjectRepository([buildProject()])..shouldFail = true;
    await pumpExplore(tester, projects: projects);
    projects.shouldFail = false;

    await tester.tap(find.text('Coba lagi'));
    await pumpFrames(tester);

    expect(projects.callCount, 2);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.byType(ProjectCard), findsAtLeastNWidgets(1));
  });

  testWidgets('a slow load cannot replace the result of a newer one', (
    tester,
  ) async {
    // Opening the box up front keeps the offline read inside the fake-async
    // frame instead of waiting on real file I/O.
    await tester.runAsync(
      () => Hive.openBox<dynamic>(SavedProjectStore.boxName),
    );
    final projects = _DelayedRepository();

    await tester.pumpWidget(
      wrapPage(
        ExplorePage(
          projectRepository: projects,
          filterRepository: FakeFilterRepository(),
        ),
      ),
    );
    await pumpFrames(tester);
    expect(projects.completers, hasLength(1));

    // Going offline starts a second load; the repository call is abandoned.
    OfflineController.instance.setOffline(true);
    await pumpFrames(tester);
    expect(projects.completers, hasLength(1));
    expect(find.byType(EmptyState), findsOneWidget);

    // The abandoned call now answers with projects that no longer match the
    // source the page switched to.
    projects.completers.single.complete([
      buildProject(id: 'p09', title: 'Hasil Basi'),
    ]);
    await pumpFrames(tester);

    expect(find.text('Hasil Basi'), findsNothing);
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('a search with no hits offers "Atur ulang filter" which resets '
      'the query and the category', (tester) async {
    final projects = FakeProjectRepository([
      buildProject(),
      buildProject(
        id: 'p02',
        title: 'Pemulihan Karang Razak',
        category: 'karang',
      ),
    ]);
    await pumpExplore(tester, projects: projects);

    await tapCategory(tester, 'karang');
    await tester.enterText(find.byType(TextField), 'tidak-ada-hasil');
    await pumpFrames(tester);

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Tidak ada proyek'), findsOneWidget);
    expect(
      find.text(
        'Tidak ada proyek yang cocok dengan kata kunci atau filter ini.',
      ),
      findsOneWidget,
    );
    expect(find.text('Atur ulang filter'), findsOneWidget);

    await tester.tap(find.text('Atur ulang filter'));
    await pumpFrames(tester);

    expect(find.byType(ProjectCard), findsAtLeastNWidgets(1));
    expect(find.byType(EmptyState), findsNothing);
    final search = tester.widget<TextField>(find.byType(TextField));
    expect(search.controller?.text, isEmpty);
    expect(categorySelector(tester).selectedId, 'semua');
    expect(await savedScopeIsActive(tester), isFalse);
  });

  testWidgets('search hides the category rail and ignores its selection until '
      'the query clears', (tester) async {
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapCategory(tester, 'karang');
    expect(categorySelector(tester).selectedId, 'karang');

    await tester.enterText(find.byType(TextField), 'Penyu');
    await pumpFrames(tester);

    // Search is a temporary scope: the rail disappears and the query reaches
    // projects outside the previously selected category.
    expect(find.byType(CategorySelector), findsNothing);
    expect(find.text('Penyu Hijau'), findsWidgets);

    await tester.enterText(find.byType(TextField), '');
    await pumpFrames(tester);

    // Clearing the search brings the rail back with the original selection.
    expect(categorySelector(tester).selectedId, 'karang');
    expect(find.text('Penyu Hijau'), findsNothing);
    expect(find.text('Pemulihan Karang Razak'), findsWidgets);
  });

  testWidgets('the clearer empty copy fits a 320dp phone at large text', (
    tester,
  ) async {
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([buildProject()]),
      size: const Size(320, 640),
      textScale: 1.3,
    );

    await tester.enterText(find.byType(TextField), 'tidak-ada-hasil');
    await pumpFrames(tester);

    // Title names the state, the body names why, and the button recovers.
    expect(find.text('Tidak ada proyek'), findsOneWidget);
    expect(
      find.text(
        'Tidak ada proyek yang cocok dengan kata kunci atau filter ini.',
      ),
      findsOneWidget,
    );
    expect(find.text('Atur ulang filter'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tapSavedScope(tester);
    expect(find.text('Belum ada proyek tersimpan'), findsOneWidget);
    expect(find.textContaining('Detail Proyek'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the results line shows the filtered count and owns the view '
      'switch', (tester) async {
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    expect(find.text('2 proyek'), findsOneWidget);
    // Both views are visible as a segmented switch, next to the results they
    // control.
    expect(
      find.descendant(
        of: find.byType(ExploreResultsBar),
        matching: find.byType(ExploreViewSwitch),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('explore.view.list')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore.view.map')), findsOneWidget);
    // Quick access is a header action; the view switch is not.
    expect(
      find.descendant(
        of: find.byType(ExploreHeader),
        matching: quickAccessTrigger(),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ExploreHeader),
        matching: find.byType(ExploreViewSwitch),
      ),
      findsNothing,
    );
  });

  testWidgets('secondary controls and the results line scroll with the list '
      'while the search and scope stay fixed', (tester) async {
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    // The category rail and the results line are part of the list, so they scroll
    // away instead of permanently eating the viewport.
    expect(
      find.descendant(
        of: projectList(),
        matching: find.byType(CategorySelector),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: projectList(),
        matching: find.byType(ExploreResultsBar),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: projectList(), matching: quickAccessTrigger()),
      findsNothing,
    );
    expect(
      find.descendant(of: projectList(), matching: find.byType(TextField)),
      findsNothing,
    );
  });

  testWidgets('the category row holds project categories only, never the '
      'saved collection', (tester) async {
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([buildProject()]),
    );

    final selector = categorySelector(tester);
    expect(selector.categoryIds, ['semua', 'penyu', 'karang']);
    expect(selector.selectedId, 'semua');
    expect(
      find.descendant(
        of: find.byType(CategorySelector),
        matching: find.text('Tersimpan'),
      ),
      findsNothing,
    );
  });

  for (final locale in const [Locale('id'), Locale('en')]) {
    for (final scale in const [1.0, 1.5]) {
      testWidgets(
        'the category rail keeps labels readable (${locale.languageCode}, '
        'text scale $scale)',
        (tester) async {
          const fullRail = [
            'semua',
            'penyu',
            'karang',
            'mangrove',
            'mamalia_laut',
            'lamun',
          ];
          await pumpExplore(
            tester,
            projects: FakeProjectRepository([buildProject()]),
            filters: FakeFilterRepository(fullRail),
            textScale: scale,
            locale: locale,
          );
          expect(categorySelector(tester).categoryIds, fullRail);
          // The rail scrolls horizontally; drag to the trailing category and
          // keep the longest label readable.
          await tester.drag(
            find.byKey(const ValueKey('explore.category.semua')),
            const Offset(-1200, 0),
          );
          await tester.pumpAndSettle();

          final label = locale.languageCode == 'en'
              ? 'Marine mammals'
              : 'Mamalia laut';
          expect(find.text(label), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('selecting a category updates the results without adding a '
      'filter token', (tester) async {
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapCategory(tester, 'karang');

    // The filled chip already shows the category; the token bar is reserved
    // for the distance/condition filters owned by the sheet.
    expect(find.byKey(const ValueKey('explore.activeFilters')), findsNothing);
    expect(categorySelector(tester).selectedId, 'karang');
    expect(find.text('1 proyek'), findsOneWidget);
  });

  testWidgets('the filter badge ignores the category chosen on the rail', (
    tester,
  ) async {
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapCategory(tester, 'karang');

    // The badge belongs to the sheet, which no longer owns category.
    expect(find.byKey(const ValueKey('explore.filterCount')), findsNothing);
  });

  testWidgets('the saved scope count follows the saved collection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await openQuickAccess(tester);
    expect(
      find.descendant(of: savedScope(), matching: find.text('0')),
      findsNothing,
    );
    await closeQuickAccess(tester);

    await tester.runAsync(() async {
      await toggleSavedProject(twoCategories().first);
    });
    await pumpFrames(tester);

    await openQuickAccess(tester);
    expect(
      find.descendant(of: savedScope(), matching: find.text('1')),
      findsOneWidget,
    );
    await closeQuickAccess(tester);
  });

  testWidgets('the saved scope invites saving a project from Project Detail '
      'when nothing is saved yet, and "Lihat semua proyek" leaves it', (
    tester,
  ) async {
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([buildProject()]),
    );

    await tapSavedScope(tester);

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.textContaining('Belum ada proyek tersimpan'), findsOneWidget);
    // The copy has to point at the place where saving actually happens.
    expect(find.textContaining('Detail Proyek'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);

    await tester.tap(find.text('Lihat semua proyek'));
    await pumpFrames(tester);

    expect(find.byType(EmptyState), findsNothing);
    expect(find.byType(ProjectCard), findsAtLeastNWidgets(1));
    expect(await savedScopeIsActive(tester), isFalse);
  });

  testWidgets('the saved scope lists only saved projects and hides '
      'the For You section', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['karang'],
    });
    await seedSavedProjects(tester, ['p02']);
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    // The section is visible before the switch, so its absence afterwards is
    // caused by the saved scope and not by the interests being empty.
    expect(find.byKey(const ValueKey('explore.forYouList')), findsOneWidget);

    await tapSavedScope(tester);

    expect(find.byKey(const ValueKey('explore.forYouList')), findsNothing);
    expect(cardCount(tester), 1);
    expect(
      find.widgetWithText(ProjectCard, 'Pemulihan Karang Razak'),
      findsOneWidget,
    );
  });

  testWidgets('a category narrows the saved projects', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await seedSavedProjects(tester, ['p01', 'p02']);
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapSavedScope(tester);
    expect(cardCount(tester), 2);

    await tapCategory(tester, 'karang');

    expect(cardCount(tester), 1);
    expect(
      find.widgetWithText(ProjectCard, 'Pemulihan Karang Razak'),
      findsOneWidget,
    );
  });

  testWidgets('the search narrows the saved projects', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await seedSavedProjects(tester, ['p01', 'p02']);
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapSavedScope(tester);

    await tester.enterText(find.byType(TextField), 'Penyu Hijau');
    await pumpFrames(tester);

    expect(cardCount(tester), 1);
    expect(find.widgetWithText(ProjectCard, 'Penyu Hijau'), findsOneWidget);
  });

  testWidgets('pressing Tersimpan again returns to the first page of Explore', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Every project is saved, so leaving the scope only changes paging.
    await seedSavedProjects(tester, [
      for (var i = 1; i <= 9; i++) 'p${i.toString().padLeft(2, '0')}',
    ]);
    await pumpExplore(tester, projects: manyProjects());

    await tapSavedScope(tester);
    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 8);

    // Same button: it is a toggle, so a second press leaves the saved scope.
    await tapSavedScope(tester);

    expect(cardCount(tester), 4);
  });

  testWidgets('saved projects that match nothing keep the controls and offer '
      'both ways back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await seedSavedProjects(tester, ['p01']);
    await pumpExplore(tester, projects: FakeProjectRepository(twoCategories()));

    await tapSavedScope(tester);
    await tapCategory(tester, 'karang');
    await tester.enterText(find.byType(TextField), 'tidak-ada-hasil');
    await pumpFrames(tester);

    // The dead-end is gone: the count stays, while the category rail is hidden
    // during an active search.
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byType(CategorySelector), findsNothing);
    expect(find.byKey(const ValueKey('explore.resultsCount')), findsOneWidget);
    expect(
      find.text(
        'Tidak ada proyek tersimpan yang cocok dengan pencarian. '
        'Hapus kata kunci untuk melihat semuanya.',
      ),
      findsOneWidget,
    );
    expect(find.text('Atur ulang filter'), findsNothing);
    // The primary button clears the search and category, so it is labelled by
    // that outcome instead of by "see all categories".
    expect(find.text('Tampilkan semua proyek tersimpan'), findsOneWidget);
    expect(find.text('Lihat semua proyek'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);

    // Primary: every saved project again, still inside Tersimpan.
    await tester.tap(find.text('Tampilkan semua proyek tersimpan'));
    await pumpFrames(tester);

    expect(find.byType(EmptyState), findsNothing);
    expect(await savedScopeIsActive(tester), isTrue);
    expect(categorySelector(tester).selectedId, 'semua');
    expect(find.widgetWithText(ProjectCard, 'Penyu Hijau'), findsOneWidget);
    expect(find.text('1 proyek'), findsOneWidget);
    final search = tester.widget<TextField>(find.byType(TextField));
    expect(search.controller?.text, isEmpty);

    // A category-only miss names the category; the secondary action leaves
    // the saved collection but keeps that category.
    await tapCategory(tester, 'karang');
    expect(
      find.text('Tidak ada proyek tersimpan di kategori Karang'),
      findsOneWidget,
    );

    await tester.tap(find.text('Lihat semua proyek'));
    await pumpFrames(tester);

    expect(find.byType(EmptyState), findsNothing);
    expect(await savedScopeIsActive(tester), isFalse);
    expect(categorySelector(tester).selectedId, 'karang');
    expect(
      find.widgetWithText(ProjectCard, 'Pemulihan Karang Razak'),
      findsOneWidget,
    );
  });

  testWidgets('the quick access trigger keeps a comfortable touch target', (
    tester,
  ) async {
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([buildProject()]),
    );

    final size = tester.getSize(quickAccessTrigger());
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('only the first page of projects is shown after loading', (
    tester,
  ) async {
    // No interests at all, so the For You section adds nothing and the card
    // count is the list page.
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: manyProjects());

    expect(cardCount(tester), 4);
  });

  testWidgets('scrolling near the bottom shows a small skeleton, then appends '
      'the next page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: manyProjects());

    await scrollToNextPage(tester);
    expect(find.byType(Skeleton), findsOneWidget);

    await settlePageLoad(tester);
    expect(find.byType(Skeleton), findsNothing);
    expect(cardCount(tester), 8);
  });

  testWidgets('scrolling to the end reveals every project and leaves no '
      'skeleton behind', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: manyProjects());
    expect(cardCount(tester), 4);

    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 8);

    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 9);
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('pull to refresh goes back to the first page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final projects = manyProjects();
    await pumpExplore(tester, projects: projects);
    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    await scrollToTop(tester);

    await pullToRefresh(tester);

    expect(projects.callCount, 2);
    expect(cardCount(tester), 4);
  });

  testWidgets('changing the search and clearing it both go back to the first '
      'page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: manyProjects());
    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 8);

    // Every title contains "karang", so the query keeps all 9 matches.
    await tester.enterText(find.byType(TextField), 'karang');
    await pumpFrames(tester);
    expect(cardCount(tester), 4);

    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 8);

    await tester.tap(find.byIcon(Icons.clear));
    await pumpFrames(tester);
    expect(cardCount(tester), 4);
  });

  testWidgets('changing the category goes back to the first page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpExplore(tester, projects: manyProjects());
    await scrollToNextPage(tester);
    await settlePageLoad(tester);
    expect(cardCount(tester), 8);

    await tapCategory(tester, 'penyu');

    // All 9 projects are "penyu", so the category keeps every match.
    expect(cardCount(tester), 4);
  });

  // The horizontal For You cards remain usable with longer titles and larger
  // text settings.
  for (final textScale in const [1.0, 1.3]) {
    testWidgets('the For You list fits long and short titles at text scale '
        '$textScale', (tester) async {
      SharedPreferences.setMockInitialValues({
        AppConfig.interestsKey: ['penyu'],
      });
      await pumpExplore(
        tester,
        textScale: textScale,
        projects: FakeProjectRepository([
          buildProject(
            id: 'p01',
            title:
                'Pemulihan Populasi Penyu Hijau dan Bertelur di Pantai Timur',
          ),
          buildProject(id: 'p02', title: 'Penyu Hijau'),
          buildProject(id: 'p03', title: 'Penyu Belimbing'),
          buildProject(id: 'p04', title: 'Monitoring Sarana Turtle Beach'),
        ]),
      );

      final section = find.byKey(const ValueKey('explore.forYouList'));
      final cards = find.descendant(
        of: section,
        matching: find.byType(ProjectCard),
      );
      expect(cards, findsAtLeastNWidgets(1));
      for (final element in cards.evaluate()) {
        expect((element.widget as ProjectCard).rail, isTrue);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an onboarding interest reaches its project categories', (
    tester,
  ) async {
    // Onboarding stores "terumbu_karang"; the project is categorised "karang".
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['terumbu_karang'],
    });
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([
        buildProject(id: 'p01', title: 'Penyu Hijau', category: 'penyu'),
        buildProject(id: 'p02', title: 'Pemulihan Karang', category: 'karang'),
      ]),
    );

    final section = find.byKey(const ValueKey('explore.forYouList'));
    expect(section, findsOneWidget);
    expect(
      find.descendant(of: section, matching: find.text('Pemulihan Karang')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: section, matching: find.text('Penyu Hijau')),
      findsNothing,
    );
  });

  testWidgets('For You scrolls horizontally without pager decoration', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['penyu'],
    });
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([
        buildProject(id: 'p01', title: 'Penyu Hijau'),
        buildProject(id: 'p02', title: 'Penyu Belimbing'),
        buildProject(id: 'p03', title: 'Penyu Sisik'),
      ]),
    );

    final section = find.byKey(const ValueKey('explore.forYouList'));
    final cards = find.descendant(
      of: section,
      matching: find.byType(ProjectCard),
    );
    expect(tester.widget<ListView>(section).scrollDirection, Axis.horizontal);
    expect(cards, findsAtLeastNWidgets(1));
    expect(find.text('1 / 3'), findsNothing);

    final scrollable = find.descendant(
      of: section,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    await tester.drag(section, const Offset(-240, 0));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  for (final width in const [360.0, 393.0, 412.0, 700.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('the For You list fits at ${width}dp, text scale $scale', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          AppConfig.interestsKey: ['penyu'],
        });
        await pumpExplore(
          tester,
          size: Size(width, 1600),
          textScale: scale,
          projects: FakeProjectRepository([
            for (var i = 1; i <= 3; i++)
              buildProject(
                id: 'p0$i',
                title: 'Pemulihan Populasi Penyu Hijau Nomor $i',
              ),
            buildProject(
              id: 'p04',
              title: 'Pemulihan Terumbu Karang',
              category: 'karang',
            ),
          ]),
        );
        expect(tester.takeException(), isNull);

        final cards = find.descendant(
          of: find.byKey(const ValueKey('explore.forYouList')),
          matching: find.byType(ProjectCard),
        );
        expect(
          tester
              .widget<ListView>(
                find.byKey(const ValueKey('explore.forYouList')),
              )
              .scrollDirection,
          Axis.horizontal,
        );
        expect(cards, findsAtLeastNWidgets(1));
        final first = cards.first;
        final rect = tester.getRect(first);
        expect(rect.left, 16);
        expect(rect.right, lessThanOrEqualTo(width));
        expect((first.evaluate().single.widget as ProjectCard).rail, isTrue);

        // The interest deck opens its project on tap and keeps the first
        // viewport for the deck, dots and category chips: no Donate button.
        expect(
          find.descendant(of: first, matching: find.text('Donasi')),
          findsNothing,
        );
      });
    }
  }

  testWidgets('the filled layout holds at 320dp and 1.6x text', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppConfig.interestsKey: ['penyu'],
    });
    await pumpExplore(
      tester,
      size: const Size(320, 640),
      textScale: 1.6,
      projects: FakeProjectRepository([
        buildProject(id: 'p01', title: 'Peneluruhan Penyu di Pantai Sukamade'),
        buildProject(id: 'p02', title: 'Karang Sehat', category: 'karang'),
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the search field stays usable with the keyboard inset', (
    tester,
  ) async {
    // 900 physical px at DPR 3 = a 300dp keyboard covering the lower half.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await pumpExplore(
      tester,
      projects: FakeProjectRepository([buildProject()]),
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Project repository whose reads the test completes by hand, to model a slow
/// request finishing after a newer one.
class _DelayedRepository implements ProjectRepository {
  final completers = <Completer<List<Project>>>[];

  @override
  Future<List<Project>> getProjects({String? category}) {
    final completer = Completer<List<Project>>();
    completers.add(completer);
    return completer.future;
  }

  @override
  Future<Project?> getProjectById(String id) async => null;

  @override
  Future<List<Project>> getProjectsByOrgId(String orgId) async => const [];
}
