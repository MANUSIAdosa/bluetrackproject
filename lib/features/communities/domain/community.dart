/// Coastal community (Komunitas Pesisir): list, search and filter (step 1)
/// and the detail profile (step 2).
library;

/// The four activity focuses a community can be filtered by.
enum CommunityFocus {
  nelayanKecil('nelayan_kecil'),
  pengelolaMangrove('pengelola_mangrove'),
  budidayaRumputLaut('budidaya_rumput_laut'),
  ekowisata('ekowisata');

  const CommunityFocus(this.id);

  /// Stable id used by the mock asset and in widget keys.
  final String id;

  /// Localization key of the focus label.
  String get labelKey => 'community_focus_$id';

  /// Null for an unknown id, so one bad mock row never breaks the list.
  static CommunityFocus? tryParse(Object? raw) {
    for (final focus in values) {
      if (focus.id == raw) return focus;
    }
    return null;
  }
}

/// One coastal community.
class Community {
  const Community({
    required this.id,
    required this.name,
    required this.region,
    required this.focus,
    required this.members,
    this.profile,
    this.orgId,
    this.projectIds = const [],
  });

  final String id;
  final String name;

  /// Regency/city and province, e.g. "Demak, Jawa Tengah".
  final String region;
  final CommunityFocus focus;
  final int members;

  /// Story shown in the detail sheet (step 2). Null when the mock row has
  /// none; the sheet then shows the identity alone.
  final CommunityProfile? profile;

  /// The accompanying organization (`organizations.json` id), step 3.
  final String? orgId;

  /// Related projects (`projects.json` ids) in display order, step 3. The
  /// first one that resolves is the target of the support button.
  final List<String> projectIds;

  /// True when the sheet has an organization or projects to show.
  bool get hasLinks => orgId != null || projectIds.isNotEmpty;
}

/// Mock copy in both app languages. Indonesian is required; English falls
/// back to it so a missing translation never leaves a blank line.
class LocalizedText {
  const LocalizedText(this.id, [this.en]);

  final String id;
  final String? en;

  String resolve(String languageCode) {
    final english = en;
    if (languageCode == 'en' && english != null && english.isNotEmpty) {
      return english;
    }
    return id;
  }
}

/// What a community needs help with. Shown as information only in step 2.
enum CommunitySupportNeed {
  relawan('relawan'),
  peralatan('peralatan'),
  pelatihan('pelatihan'),
  bibit('bibit'),
  aksesPasar('akses_pasar'),
  pendanaan('pendanaan'),
  promosi('promosi'),
  kajian('kajian');

  const CommunitySupportNeed(this.id);

  final String id;

  String get labelKey => 'community_need_$id';

  static CommunitySupportNeed? tryParse(Object? raw) {
    for (final need in values) {
      if (need.id == raw) return need;
    }
    return null;
  }
}

/// One running program and what it changes for the community.
class CommunityProgram {
  const CommunityProgram({
    required this.iconKey,
    required this.name,
    required this.benefit,
  });

  /// Mock glyph id (e.g. `mangrove`, `patrol`); unknown ids get a default.
  final String iconKey;
  final LocalizedText name;
  final LocalizedText benefit;
}

/// Illustrative voice from the community. Always labelled in the UI as an
/// example narrative, never as a real testimonial.
class CommunityStory {
  const CommunityStory({required this.quote, required this.speaker});

  final LocalizedText quote;

  /// A role, never a personal name (e.g. "Petani rumput laut").
  final LocalizedText speaker;
}

/// The detail behind a community card.
class CommunityProfile {
  const CommunityProfile({
    this.foundedYear,
    this.tagline,
    this.summary,
    this.activities = const [],
    this.whyItMatters,
    this.programs = const [],
    this.needs = const [],
    this.story,
  });

  final int? foundedYear;
  final LocalizedText? tagline;
  final LocalizedText? summary;
  final List<LocalizedText> activities;
  final LocalizedText? whyItMatters;
  final List<CommunityProgram> programs;
  final List<CommunitySupportNeed> needs;
  final CommunityStory? story;
}

/// Lower-cases and trims the query and collapses inner whitespace, so
/// "  TELUK   benoa " matches "Teluk Benoa".
String normalizeCommunityQuery(String query) =>
    query.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Applies search (name or region, case-insensitive) and the focus filter
/// together. Order is preserved, so results never jump around.
List<Community> filterCommunities(
  List<Community> communities, {
  String query = '',
  CommunityFocus? focus,
}) {
  final needle = normalizeCommunityQuery(query);
  return [
    for (final community in communities)
      if ((focus == null || community.focus == focus) &&
          (needle.isEmpty ||
              normalizeCommunityQuery(community.name).contains(needle) ||
              normalizeCommunityQuery(community.region).contains(needle)))
        community,
  ];
}
