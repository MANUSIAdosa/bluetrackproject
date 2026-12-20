import 'dart:convert';
import 'dart:io';

import 'package:blue_track/core/localization/app_localizations.dart';
import 'package:blue_track/core/state/app_state.dart';
import 'package:blue_track/core/theme/app_theme.dart';
import 'package:blue_track/features/communities/application/community_providers.dart';
import 'package:blue_track/features/communities/data/community_repository.dart';
import 'package:blue_track/features/communities/domain/community.dart';
import 'package:blue_track/features/communities/presentation/communities_page.dart';
import 'package:blue_track/features/communities/presentation/widgets/community_card.dart';
import 'package:blue_track/features/communities/presentation/widgets/community_detail_sheet.dart';
import 'package:blue_track/features/explore/data/project_repository.dart';
import 'package:blue_track/features/explore/domain/project.dart';
import 'package:blue_track/shared/widgets/project_card.dart';
import 'package:blue_track/features/notification/application/notification_providers.dart';
import 'package:blue_track/features/organization/data/organization_repository.dart';
import 'package:blue_track/features/organization/domain/organization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/test_harness.dart';

/// Komunitas Pesisir steps 2 and 3: the detail bottom sheet, its partner
/// organization, related projects and support action.
///
/// The real mock assets are parsed once with plain file IO (outside fake
/// async) and served through in-memory repositories, so every test runs
/// against the same data the app ships. The app runs on a GoRouter whose
/// organization, project and donation routes are stubs, so navigation is
/// checked without pulling in those features.

final List<Community> _communities = parseCommunities(
  jsonDecode(File('assets/mock/communities.json').readAsStringSync()),
);

class _MemoryCommunityRepository implements CommunityRepository {
  const _MemoryCommunityRepository(this.communities);

  final List<Community> communities;

  @override
  Future<List<Community>> getCommunities() async => communities;
}

final List<Organization> _organizations = [
  for (final row in jsonDecode(
    File('assets/mock/organizations.json').readAsStringSync(),
  ) as List)
    Organization.fromJson(row as Map<String, dynamic>),
];

final List<Project> _projects = [
  for (final row in jsonDecode(
    File('assets/mock/projects.json').readAsStringSync(),
  ) as List)
    Project.fromJson(row as Map<String, dynamic>),
];

Organization _org(String id) => _organizations.firstWhere((o) => o.id == id);
Project _project(String id) => _projects.firstWhere((p) => p.id == id);

class _MemoryOrganizationRepository implements OrganizationRepository {
  _MemoryOrganizationRepository({this.failures = 0});

  /// Calls that throw before the repository starts answering.
  int failures;

  @override
  Future<Organization?> getById(String id) async {
    if (failures > 0) {
      failures--;
      throw StateError('organization data unavailable');
    }
    for (final organization in _organizations) {
      if (organization.id == id) return organization;
    }
    return null;
  }
}

class _MemoryProjectRepository implements ProjectRepository {
  const _MemoryProjectRepository();

  @override
  Future<List<Project>> getProjects({String? category}) async => _projects;

  @override
  Future<Project?> getProjectById(String id) async {
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  @override
  Future<List<Project>> getProjectsByOrgId(String orgId) async => [
    for (final project in _projects)
      if (project.orgId == orgId) project,
  ];
}

/// A destination page that only names itself, standing in for the existing
/// organization, project and donation pages.
Widget _stub(String key) => Scaffold(
  key: ValueKey(key),
  appBar: AppBar(),
  body: Center(child: Text(key)),
);

Widget _app({
  Locale locale = const Locale('id'),
  OrganizationRepository? organizations,
}) {
  final router = GoRouter(
    initialLocation: '/communities',
    routes: [
      GoRoute(path: '/communities', builder: (_, _) => const CommunitiesPage()),
      GoRoute(
        path: '/org/:id',
        builder: (_, state) => _stub('org-${state.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/project/:id',
        builder: (_, state) => _stub('project-${state.pathParameters['id']}'),
      ),
      GoRoute(
        path: '/donate/:projectId',
        builder: (_, state) =>
            _stub('donate-${state.pathParameters['projectId']}'),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      notificationRepositoryProvider.overrideWithValue(
        FakeNotificationRepository(fakeNotificationSeed),
      ),
      communityRepositoryProvider.overrideWithValue(
        _MemoryCommunityRepository(_communities),
      ),
      communityOrganizationRepositoryProvider.overrideWithValue(
        organizations ?? _MemoryOrganizationRepository(),
      ),
      communityProjectRepositoryProvider.overrideWithValue(
        const _MemoryProjectRepository(),
      ),
    ],
    child: MaterialApp.router(
      theme: buildAppTheme(),
      locale: locale,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

void _phone(WidgetTester tester, {double textScale = 1}) {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _pumpPage(
  WidgetTester tester, {
  Locale? locale,
  OrganizationRepository? organizations,
}) async {
  await tester.pumpWidget(
    _app(locale: locale ?? const Locale('id'), organizations: organizations),
  );
  await tester.pumpAndSettle();
}

Finder _card(String id) => find.byKey(ValueKey('community-card-$id'));

Future<void> _open(WidgetTester tester, String id) async {
  await tester.scrollUntilVisible(
    _card(id),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(_card(id));
  await tester.pumpAndSettle();
}

Future<void> _closeWithButton(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('community-detail-close')));
  await tester.pumpAndSettle();
}

/// The arrow in a stub page's app bar (tester.pageBack looks for the
/// English tooltip, the app runs in Indonesian).
Future<void> _tapAppBarBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Community _byId(String id) => _communities.firstWhere((c) => c.id == id);

final Finder _chapter = find.byKey(const ValueKey('community-support-chapter'));
final Finder _cta = find.byKey(const ValueKey('community-support-cta'));
Finder _orgTile(String id) => find.byKey(ValueKey('community-org-$id'));
Finder _related(String id) =>
    find.byKey(ValueKey('community-related-project-$id'));

/// Scrolls the sheet until [finder] is built and visible.
Future<void> _scrollSheetTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('community-detail-scroll')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => OfflineController.instance.setOffline(false));
  tearDown(() => OfflineController.instance.setOffline(false));

  group('mock data', () {
    test('setiap komunitas punya profil lengkap untuk detail', () {
      expect(_communities, hasLength(6));
      for (final community in _communities) {
        final profile = community.profile;
        expect(profile, isNotNull, reason: community.id);
        expect(profile!.summary, isNotNull, reason: community.id);
        expect(profile.whyItMatters, isNotNull, reason: community.id);
        expect(profile.activities, isNotEmpty, reason: community.id);
        expect(profile.programs.length, greaterThanOrEqualTo(2));
        expect(profile.needs, isNotEmpty, reason: community.id);
        expect(profile.story, isNotNull, reason: community.id);
        for (final program in profile.programs) {
          // Both languages are filled, so English never falls back silently.
          expect(program.name.en, isNotEmpty);
          expect(program.benefit.en, isNotEmpty);
        }
      }
    });

    test('profil rusak tidak menghapus komunitas dari daftar', () {
      final parsed = parseCommunities({
        'communities': [
          {
            'id': 'x1',
            'name': 'Uji',
            'region': 'Wilayah',
            'focus': 'ekowisata',
            'members': 3,
            'profile': {
              'programs': [
                {'name': 'Tanpa manfaat'},
              ],
              'needs': ['tidak_dikenal', 'relawan'],
              'story': {'quote': 'Tanpa pembicara'},
            },
          },
        ],
      });
      expect(parsed, hasLength(1));
      final profile = parsed.single.profile!;
      expect(profile.programs, isEmpty);
      expect(profile.needs, [CommunitySupportNeed.relawan]);
      expect(profile.story, isNull);
    });
  });

  testWidgets('kartu bisa diketuk dan membuka detail komunitas yang sesuai', (
    tester,
  ) async {
    await _pumpPage(tester);
    final community = _byId('c02');
    final profile = community.profile!;

    // Affordance: the card announces itself as a button with a chevron.
    expect(
      find.descendant(
        of: _card('c02'),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );

    await _open(tester, 'c02');

    expect(find.byType(CommunityDetailSheet), findsOneWidget);
    final sheet = find.byType(CommunityDetailSheet);
    expect(
      find.descendant(
        of: sheet,
        matching: find.byKey(const ValueKey('community-detail-name')),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('community-detail-name')))
          .data,
      community.name,
    );
    expect(
      find.descendant(of: sheet, matching: find.text(community.region)),
      findsOneWidget,
    );
    expect(find.text(profile.tagline!.id), findsOneWidget);
    expect(find.text(profile.summary!.id), findsOneWidget);
    expect(find.text('Profil komunitas'), findsOneWidget);

    // Sections are checked in reading order. Example narrative first: it is
    // labelled as such before the quote.
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-story-disclaimer')),
    );
    expect(find.text('Contoh narasi, bukan testimoni nyata'), findsOneWidget);
    expect(find.text(profile.story!.quote.id), findsOneWidget);
    expect(
      tester.getRect(find.text('Contoh narasi, bukan testimoni nyata')).top,
      lessThan(tester.getRect(find.text(profile.story!.quote.id)).top),
    );

    // Programs: name and benefit of every program.
    for (final program in profile.programs) {
      await _scrollSheetTo(tester, find.text(program.name.id));
      expect(find.text(program.name.id), findsOneWidget);
      expect(
        find.textContaining(program.benefit.id, findRichText: true),
        findsOneWidget,
      );
    }

    // Support needs are chips, one per need, and nothing to donate or join.
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-needs')),
    );
    for (final need in profile.needs) {
      expect(
        find.byKey(ValueKey('community-detail-need-${need.id}')),
        findsOneWidget,
      );
    }
    // Needs describe the community; nothing in that section is an action.
    final needs = find.byKey(const ValueKey('community-detail-needs'));
    expect(
      find.descendant(of: needs, matching: find.byType(ActionChip)),
      findsNothing,
    );
    expect(
      find.descendant(of: needs, matching: find.byType(ButtonStyleButton)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('setiap kartu membuka data komunitasnya sendiri', (tester) async {
    await _pumpPage(tester);

    for (final community in _communities) {
      await _open(tester, community.id);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('community-detail-name')))
            .data,
        community.name,
        reason: community.id,
      );
      expect(
        find.byKey(ValueKey('community-detail-${community.id}')),
        findsOneWidget,
      );
      expect(
        find.text(community.profile!.tagline!.id),
        findsOneWidget,
        reason: community.id,
      );
      await _closeWithButton(tester);
      expect(find.byType(CommunityDetailSheet), findsNothing);
    }
  });

  testWidgets('sheet terbuka 90 persen dengan drag handle dan tombol tutup', (
    tester,
  ) async {
    _phone(tester);
    await _pumpPage(tester);
    await _open(tester, 'c01');

    final sheetRect = tester.getRect(find.byType(BottomSheet));
    final screenHeight = tester.view.physicalSize.height;
    // Sheet content (DraggableScrollableSheet) starts at 90% of the space.
    final content = tester.getRect(find.byType(DraggableScrollableSheet));
    expect(sheetRect.bottom, closeTo(screenHeight, 1));
    expect(content.height + 48, closeTo(sheetRect.height, 1));
    expect(sheetRect.height / screenHeight, closeTo(0.9, 0.08));

    // Drag handle from the theme's modal and a 48dp close button.
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.bySemanticsLabel(RegExp('Tutup|Close|Dismiss|Tarik')),
      ),
      findsWidgets,
    );
    final close = find.byKey(const ValueKey('community-detail-close'));
    expect(tester.getSize(close).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
    expect(find.byTooltip('Tutup detail komunitas'), findsOneWidget);
  });

  testWidgets('hanya satu sheet meski kartu diketuk dua kali cepat', (
    tester,
  ) async {
    await _pumpPage(tester);

    final card = tester.widget<CommunityCard>(find.byType(CommunityCard).first);
    card.onTap!();
    card.onTap!();
    await tester.pump();
    final second = tester.widget<CommunityCard>(
      find.byType(CommunityCard).at(1),
    );
    second.onTap!();
    await tester.pumpAndSettle();

    expect(find.byType(CommunityDetailSheet), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);

    await _closeWithButton(tester);
    expect(find.byType(BottomSheet), findsNothing);

    // Once closed, a card opens again normally.
    await _open(tester, 'c03');
    expect(find.byType(CommunityDetailSheet), findsOneWidget);
  });

  testWidgets(
    'pencarian, filter, dan posisi scroll tetap setelah detail ditutup',
    (tester) async {
      _phone(tester);
      await _pumpPage(tester);

      // Search + focus filter.
      await tester.enterText(
        find.byKey(const ValueKey('community-search')),
        'a',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('community-focus-rail')),
          matching: find.text('Nelayan kecil'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CommunityCard), findsNWidgets(2));

      // Scroll so the last result sits in view, then remember the offset.
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(_card('c06'), 120, scrollable: list);
      await tester.pumpAndSettle();
      final before = tester.state<ScrollableState>(list).position.pixels;
      expect(before, greaterThan(0));

      await tester.tap(_card('c06'));
      await tester.pumpAndSettle();
      expect(find.byType(CommunityDetailSheet), findsOneWidget);
      await _closeWithButton(tester);

      expect(tester.state<ScrollableState>(list).position.pixels, before);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('community-search')))
            .controller!
            .text,
        'a',
      );
      expect(find.byType(CommunityCard), findsNWidgets(2));
      expect(find.text('2 dari 6 komunitas'), findsOneWidget);
    },
  );

  testWidgets('tombol kembali sistem dan tombol akhir menutup detail', (
    tester,
  ) async {
    await _pumpPage(tester);

    await _open(tester, 'c04');
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(CommunityDetailSheet), findsNothing);
    expect(find.byType(CommunitiesPage), findsOneWidget);

    await _open(tester, 'c04');
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-back')),
    );
    expect(
      find.text('Itu seluruh profil Pesona Bahari Wakatobi.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('community-detail-back')));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityDetailSheet), findsNothing);
  });

  testWidgets('menarik sheet ke bawah dari puncak menutup detail', (
    tester,
  ) async {
    _phone(tester);
    await _pumpPage(tester);
    await _open(tester, 'c05');

    await tester.fling(
      find.byKey(const ValueKey('community-detail-hero')),
      const Offset(0, 600),
      2500,
    );
    await tester.pumpAndSettle();
    expect(find.byType(CommunityDetailSheet), findsNothing);
    expect(find.byType(CommunitiesPage), findsOneWidget);
  });

  testWidgets('kartu yang baru dibuka tetap ditandai lalu kembali normal', (
    tester,
  ) async {
    await _pumpPage(tester);
    await _open(tester, 'c01');
    expect(
      tester
          .widget<CommunityCard>(find.byType(CommunityCard).first)
          .highlighted,
      isTrue,
    );
    // Only the opened card is marked.
    expect(
      tester
          .widget<CommunityCard>(find.byType(CommunityCard).at(1))
          .highlighted,
      isFalse,
    );

    await _closeWithButton(tester);
    // Still marked right after closing, so the eye lands back on it…
    expect(
      tester
          .widget<CommunityCard>(find.byType(CommunityCard).first)
          .highlighted,
      isTrue,
    );
    // …then the outline fades away on its own.
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CommunityCard>(find.byType(CommunityCard).first)
          .highlighted,
      isFalse,
    );
  });

  testWidgets('nama komunitas muncul di bar atas setelah hero tergulir', (
    tester,
  ) async {
    _phone(tester);
    await _pumpPage(tester);
    await _open(tester, 'c03');

    expect(
      find.byKey(const ValueKey('community-detail-bar-eyebrow')),
      findsOneWidget,
    );
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-programs')),
    );
    expect(
      find.byKey(const ValueKey('community-detail-bar-name')),
      findsOneWidget,
    );
  });

  testWidgets('detail tetap tampil lengkap saat offline', (tester) async {
    await _pumpPage(tester);
    OfflineController.instance.setOffline(true);
    await tester.pumpAndSettle();

    await _open(tester, 'c06');
    expect(find.byType(CommunityDetailSheet), findsOneWidget);
    expect(
      find.byKey(const ValueKey('community-detail-offline')),
      findsOneWidget,
    );
    expect(find.text(_byId('c06').profile!.summary!.id), findsOneWidget);
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-needs')),
    );
    // Partner, related projects and the support action come from bundled
    // data too, so they stay available offline.
    await _scrollSheetTo(tester, _orgTile('o05'));
    await _scrollSheetTo(tester, _cta);
    expect(_related('p01'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('teks bahasa Inggris dipakai saat locale en', (tester) async {
    await _pumpPage(tester, locale: const Locale('en'));
    await _open(tester, 'c02');

    expect(find.text('Community profile'), findsOneWidget);
    expect(find.text(_byId('c02').profile!.tagline!.en!), findsOneWidget);
    await _scrollSheetTo(
      tester,
      find.byKey(const ValueKey('community-detail-story-disclaimer')),
    );
    expect(
      find.text('Example narrative, not a real testimonial'),
      findsOneWidget,
    );
    await _scrollSheetTo(tester, _cta);
    expect(find.text('Accompanied by'), findsOneWidget);
    expect(find.text('Related projects'), findsOneWidget);
    expect(
      find.text('100% of donations go to the program (Fund A)'),
      findsOneWidget,
    );
    expect(find.text('Support related project'), findsOneWidget);
  });

  for (final scale in const [1.0, 2.0]) {
    testWidgets(
      'tanpa overflow pada 360dp dan teks ${(scale * 100).round()}%',
      (tester) async {
        _phone(tester, textScale: scale);
        await _pumpPage(tester);

        for (final community in _communities) {
          await _open(tester, community.id);
          expect(tester.takeException(), isNull, reason: community.id);
          await _scrollSheetTo(tester, _cta);
          expect(tester.takeException(), isNull, reason: community.id);
          expect(tester.getSize(_cta).height, greaterThanOrEqualTo(52));
          await _scrollSheetTo(
            tester,
            find.byKey(const ValueKey('community-detail-back')),
          );
          expect(tester.takeException(), isNull, reason: community.id);
          await _closeWithButton(tester);
        }
      },
    );
  }

  group('step 3: pendamping, proyek terkait, dan dukungan', () {
    test(
      'tautan diambil dari orgId dan projectIds, urut, maksimal tiga',
      () async {
        final community = parseCommunities({
          'communities': [
            {
              'id': 'x1',
              'name': 'Uji',
              'region': 'Wilayah',
              'focus': 'ekowisata',
              'members': 3,
              'orgId': 'o02',
              'projectIds': ['p05', 'tidak-ada', 'p01', 'p05', 'p02', 'p03'],
            },
          ],
        }).single;
        final container = ProviderContainer(
          overrides: [
            communityOrganizationRepositoryProvider.overrideWithValue(
              _MemoryOrganizationRepository(),
            ),
            communityProjectRepositoryProvider.overrideWithValue(
              const _MemoryProjectRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);
        final provider = communityLinksProvider(community);
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);

        final links = await container.read(provider.future);
        expect(links.organization?.id, 'o02');
        // Unknown ids are skipped, duplicates dropped, order kept, capped at 3.
        expect(links.projects.map((p) => p.id), ['p05', 'p01', 'p02']);
        expect(links.supportTarget?.id, 'p05');
      },
    );

    test('setiap komunitas mock menunjuk organisasi dan proyek yang ada', () {
      for (final community in _communities) {
        expect(
          _organizations.any((o) => o.id == community.orgId),
          isTrue,
          reason: community.id,
        );
        expect(community.projectIds, isNotEmpty, reason: community.id);
        for (final id in community.projectIds) {
          expect(_projects.any((p) => p.id == id), isTrue, reason: id);
        }
      }
    });

    testWidgets('organisasi pendamping sesuai komunitas yang dipilih', (
      tester,
    ) async {
      await _pumpPage(tester);

      for (final community in _communities) {
        final organization = _org(community.orgId!);
        await _open(tester, community.id);
        await _scrollSheetTo(tester, _orgTile(organization.id));
        expect(
          find.descendant(
            of: _orgTile(organization.id),
            matching: find.textContaining(
              organization.name,
              findRichText: true,
            ),
          ),
          findsOneWidget,
          reason: community.id,
        );
        // Exactly one partner, the one named by the community's orgId.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('community-org-'),
          ),
          findsOneWidget,
          reason: community.id,
        );
        await _closeWithButton(tester);
      }
    });

    testWidgets('mengetuk pendamping membuka profil organisasinya', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _open(tester, 'c02');
      await _scrollSheetTo(tester, _orgTile('o03'));
      expect(find.text('Lihat profil organisasi'), findsOneWidget);

      await tester.tap(_orgTile('o03'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('org-o03')), findsOneWidget);

      // Back (app bar arrow) returns to the sheet where the reader left it.
      await _tapAppBarBack(tester);
      await tester.pumpAndSettle();
      expect(find.byType(CommunityDetailSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('org-o03')), findsNothing);
      expect(_orgTile('o03').hitTestable(), findsOneWidget);
    });

    testWidgets('ketuk ganda pendamping hanya membuka satu profil', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _open(tester, 'c01');
      await _scrollSheetTo(tester, _orgTile('o01'));

      final row = tester.widget<InkWell>(
        find.descendant(of: _orgTile('o01'), matching: find.byType(InkWell)),
      );
      row.onTap!();
      row.onTap!();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('org-o01'), skipOffstage: false),
        findsOneWidget,
      );

      // System back returns to the sheet, a second back closes it.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(CommunityDetailSheet), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(CommunityDetailSheet), findsNothing);
      expect(find.byType(CommunitiesPage), findsOneWidget);
    });

    testWidgets('proyek terkait sesuai komunitas, urut, maksimal tiga', (
      tester,
    ) async {
      await _pumpPage(tester);

      for (final community in _communities) {
        final expected = community.projectIds.take(3).toList();
        await _open(tester, community.id);
        await _scrollSheetTo(tester, _related(expected.first));

        final cards = find.descendant(
          of: _chapter,
          matching: find.byType(ProjectCard),
        );
        expect(cards, findsNWidgets(expected.length), reason: community.id);
        var previousTop = double.negativeInfinity;
        for (final id in expected) {
          final card = tester.widget<ProjectCard>(
            find.descendant(
              of: _related(id),
              matching: find.byType(ProjectCard),
            ),
          );
          // The existing compact project card, fed the real project data.
          expect(card.project.id, id);
          expect(card.compact, isTrue);
          final top = tester.getRect(_related(id)).top;
          expect(top, greaterThan(previousTop), reason: id);
          previousTop = top;
        }
        await _closeWithButton(tester);
      }
    });

    testWidgets('setiap proyek terkait membuka detail proyeknya', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _open(tester, 'c04');

      for (final id in _byId('c04').projectIds) {
        await _scrollSheetTo(tester, _related(id));
        await tester.tap(
          find.descendant(
            of: _related(id),
            matching: find.text(_project(id).title),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey('project-$id')), findsOneWidget);

        await _tapAppBarBack(tester);
        await tester.pumpAndSettle();
        expect(find.byType(CommunityDetailSheet), findsOneWidget, reason: id);
        // Wait out the double-tap lock before the next card.
        await tester.pump(const Duration(seconds: 1));
      }
    });

    testWidgets('ketuk ganda kartu proyek hanya membuka satu detail', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _open(tester, 'c01');
      await _scrollSheetTo(tester, _related('p10'));

      final point = tester.getCenter(
        find.descendant(
          of: _related('p10'),
          matching: find.text(_project('p10').title),
        ),
      );
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('project-p10'), skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets(
      'proyek tujuan dan info Fund A tampil sebelum tombol dukung 52dp',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpPage(tester);
        await _open(tester, 'c01');
        await _scrollSheetTo(tester, _cta);

        final target = _project(_byId('c01').projectIds.first);
        final targetRow = find.byKey(
          const ValueKey('community-support-target'),
        );
        expect(
          find.descendant(of: targetRow, matching: find.text(target.title)),
          findsOneWidget,
        );
        expect(
          find.text(
            'Tombol di bawah membuka donasi untuk proyek pertama di atas:',
          ),
          findsOneWidget,
        );

        final fundA = find.byKey(const ValueKey('community-support-fund-a'));
        expect(
          find.descendant(
            of: fundA,
            matching: find.text('100% donasi disalurkan ke program (Fund A)'),
          ),
          findsOneWidget,
        );
        final fundRect = tester.getRect(fundA);
        final ctaRect = tester.getRect(_cta);
        // Reading order: target project → Fund A → button, Fund A directly
        // above the button.
        expect(tester.getRect(targetRow).bottom, lessThan(fundRect.top));
        expect(fundRect.bottom, lessThanOrEqualTo(ctaRect.top));
        expect(ctaRect.top - fundRect.bottom, lessThanOrEqualTo(16));

        expect(tester.widget(_cta), isA<FilledButton>());
        expect(ctaRect.height, closeTo(52, 0.5));
        expect(
          find.descendant(
            of: _cta,
            matching: find.text('Dukung proyek terkait'),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            RegExp('Dukung proyek terkait: ${RegExp.escape(target.title)}'),
          ),
          findsOneWidget,
        );
        // What happens next is said under the button: no payment yet.
        expect(
          tester
              .getRect(find.byKey(const ValueKey('community-support-reassure')))
              .top,
          greaterThan(ctaRect.bottom),
        );
        semantics.dispose();
      },
    );

    testWidgets(
      'tombol dukung membuka donasi proyek pertama; kembali ke daftar yang sama',
      (tester) async {
        _phone(tester);
        await _pumpPage(tester);

        await tester.enterText(
          find.byKey(const ValueKey('community-search')),
          'a',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('community-focus-rail')),
            matching: find.text('Nelayan kecil'),
          ),
        );
        await tester.pumpAndSettle();
        final list = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(_card('c06'), 120, scrollable: list);
        await tester.pumpAndSettle();
        final before = tester.state<ScrollableState>(list).position.pixels;
        expect(before, greaterThan(0));

        await tester.tap(_card('c06'));
        await tester.pumpAndSettle();
        await _scrollSheetTo(tester, _cta);
        await tester.tap(_cta);
        await tester.pumpAndSettle();

        // The sheet closed first, then the donation flow of the first
        // related project opened. Nothing else happened on the way.
        final first = _byId('c06').projectIds.first;
        expect(
          find.byType(CommunityDetailSheet, skipOffstage: false),
          findsNothing,
        );
        expect(find.byKey(ValueKey('donate-$first')), findsOneWidget);

        await _tapAppBarBack(tester);
        await tester.pumpAndSettle();
        expect(find.byType(CommunitiesPage), findsOneWidget);
        expect(find.byType(CommunityDetailSheet), findsNothing);
        expect(tester.state<ScrollableState>(list).position.pixels, before);
        expect(
          tester
              .widget<TextField>(find.byKey(const ValueKey('community-search')))
              .controller!
              .text,
          'a',
        );
        expect(find.byType(CommunityCard), findsNWidgets(2));
        expect(find.text('2 dari 6 komunitas'), findsOneWidget);

        // The list is usable again: a card opens its sheet.
        await tester.pump(const Duration(seconds: 2));
        await tester.tap(_card('c06'));
        await tester.pumpAndSettle();
        expect(find.byType(CommunityDetailSheet), findsOneWidget);
      },
    );

    testWidgets('ketuk ganda tombol dukung hanya membuka satu alur donasi', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _open(tester, 'c04');
      await _scrollSheetTo(tester, _cta);

      final button = tester.widget<FilledButton>(_cta);
      button.onPressed!();
      button.onPressed!();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('donate-p09'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byType(CommunityDetailSheet, skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('tautan di hero menggulir ke bab pendamping', (tester) async {
      _phone(tester);
      await _pumpPage(tester);
      await _open(tester, 'c03');

      await tester.tap(find.byKey(const ValueKey('community-detail-jump')));
      await tester.pumpAndSettle();
      expect(_orgTile('o01').hitTestable(), findsOneWidget);
      expect(
        find.byKey(const ValueKey('community-detail-bar-name')),
        findsOneWidget,
      );
    });

    testWidgets('gagal memuat tautan memberi pesan dan bisa dicoba lagi', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        organizations: _MemoryOrganizationRepository(failures: 1),
      );
      await _open(tester, 'c01');
      final retry = find.byKey(const ValueKey('community-links-retry'));
      await _scrollSheetTo(tester, retry);
      expect(
        find.text('Pendamping dan proyek terkait belum bisa dimuat.'),
        findsOneWidget,
      );
      expect(_cta, findsNothing);

      await tester.tap(retry);
      await tester.pumpAndSettle();
      await _scrollSheetTo(tester, _cta);
      expect(_orgTile('o01'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final size in const [
      Size(360, 640),
      Size(412, 915),
      Size(800, 1280),
    ]) {
      testWidgets(
        'bab dukungan rapi di layar ${size.width.round()}x${size.height.round()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await _pumpPage(tester);
          await _open(tester, 'c04');
          await _scrollSheetTo(tester, _cta);
          expect(tester.takeException(), isNull);
          expect(tester.getSize(_cta).height, closeTo(52, 0.5));
          expect(
            tester.getSize(_orgTile('o04')).height,
            greaterThanOrEqualTo(48),
          );
          await _scrollSheetTo(
            tester,
            find.byKey(const ValueKey('community-detail-back')),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
