/// Coastal community (Komunitas Pesisir), step 1: list, search and filter.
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
  });

  final String id;
  final String name;

  /// Regency/city and province, e.g. "Demak, Jawa Tengah".
  final String region;
  final CommunityFocus focus;
  final int members;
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
