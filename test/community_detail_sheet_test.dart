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
import 'package:blue_track/features/notification/application/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_harness.dart';

/// Komunitas Pesisir step 2: the detail bottom sheet.
///
/// The real mock asset is parsed once with plain file IO (outside fake async)
/// and served through an in-memory repository, so every test runs against the
/// same data the app ships.

final List<Community> _communities = parseCommunities(
  jsonDecode(File('assets/mock/communities.json').readAsStringSync()),
);

class _MemoryCommunityRepository implements CommunityRepository {
  const _MemoryCommunityRepository(this.communities);

  final List<Community> communities;

  @override
  Future<List<Community>> getCommunities() async => communities;
}

Widget _app({Locale locale = const Locale('id')}) {
  return ProviderScope(
    overrides: [
      notificationRepositoryProvider.overrideWithValue(
        FakeNotificationRepository(fakeNotificationSeed),
      ),
      communityRepositoryProvider.overrideWithValue(
        _MemoryCommunityRepository(_communities),
      ),
    ],
    child: MaterialApp(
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
      home: const CommunitiesPage(),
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

Future<void> _pumpPage(WidgetTester tester, {Locale? locale}) async {
  await tester.pumpWidget(_app(locale: locale ?? const Locale('id')));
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

Community _byId(String id) => _communities.firstWhere((c) => c.id == id);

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
    expect(find.byType(ActionChip), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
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
}
