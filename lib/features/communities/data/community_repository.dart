import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/community.dart';

/// Data source for Komunitas Pesisir.
///
/// The page depends on this interface only, so a real API can replace the
/// mock later. The mock reads a bundled asset, which keeps the list available
/// when the device is offline.
abstract interface class CommunityRepository {
  Future<List<Community>> getCommunities();
}

/// Reads `assets/mock/communities.json`.
class MockCommunityRepository implements CommunityRepository {
  const MockCommunityRepository({
    this.delay = const Duration(milliseconds: 500),
    this.simulateFailure = false,
  });

  /// Simulated latency so the loading state is visible in the demo.
  final Duration delay;

  /// Demo switch that forces the error state.
  final bool simulateFailure;

  static const _asset = 'assets/mock/communities.json';

  @override
  Future<List<Community>> getCommunities() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (simulateFailure) {
      throw StateError('Simulated community-load failure');
    }
    final raw = await rootBundle.loadString(_asset);
    return parseCommunities(jsonDecode(raw));
  }
}

/// Maps the asset into domain models. Rows with a missing field or an unknown
/// focus are skipped instead of failing the whole list.
List<Community> parseCommunities(Object? raw) {
  if (raw is! Map<String, dynamic>) {
    throw const FormatException('communities.json must be a JSON object');
  }
  final rows = raw['communities'];
  if (rows is! List) {
    throw const FormatException('communities.json needs a "communities" list');
  }

  return [
    for (final row in rows)
      if (row is Map<String, dynamic>) ?_parseRow(row),
  ];
}

Community? _parseRow(Map<String, dynamic> row) {
  final id = row['id'];
  final name = row['name'];
  final region = row['region'];
  final members = row['members'];
  final focus = CommunityFocus.tryParse(row['focus']);
  if (id is! String ||
      name is! String ||
      region is! String ||
      members is! num ||
      focus == null) {
    return null;
  }
  return Community(
    id: id,
    name: name,
    region: region,
    focus: focus,
    members: members.toInt(),
    profile: _parseProfile(row['profile']),
    orgId: _nonEmptyString(row['orgId']),
    projectIds: _parseIds(row['projectIds']),
  );
}

String? _nonEmptyString(Object? raw) =>
    raw is String && raw.trim().isNotEmpty ? raw.trim() : null;

/// Distinct non-empty ids in their original order.
List<String> _parseIds(Object? raw) {
  if (raw is! List) return const [];
  final ids = <String>[];
  for (final item in raw) {
    final id = _nonEmptyString(item);
    if (id != null && !ids.contains(id)) ids.add(id);
  }
  return ids;
}

/// The detail is optional and parsed leniently: a malformed part drops only
/// that part, never the community from the list.
CommunityProfile? _parseProfile(Object? raw) {
  if (raw is! Map<String, dynamic>) return null;

  final activities = raw['activities'];
  final programs = raw['programs'];
  final needs = raw['needs'];
  final story = raw['story'];
  final founded = raw['foundedYear'];

  CommunityStory? parsedStory;
  if (story is Map<String, dynamic>) {
    final quote = _parseText(story['quote']);
    final speaker = _parseText(story['speaker']);
    if (quote != null && speaker != null) {
      parsedStory = CommunityStory(quote: quote, speaker: speaker);
    }
  }

  return CommunityProfile(
    foundedYear: founded is num ? founded.toInt() : null,
    tagline: _parseText(raw['tagline']),
    summary: _parseText(raw['summary']),
    activities: [
      if (activities is List)
        for (final item in activities) ?_parseText(item),
    ],
    whyItMatters: _parseText(raw['whyItMatters']),
    programs: [
      if (programs is List)
        for (final item in programs)
          if (item is Map<String, dynamic>) ?_parseProgram(item),
    ],
    needs: [
      if (needs is List)
        for (final item in needs) ?CommunitySupportNeed.tryParse(item),
    ],
    story: parsedStory,
  );
}

CommunityProgram? _parseProgram(Map<String, dynamic> raw) {
  final name = _parseText(raw['name']);
  final benefit = _parseText(raw['benefit']);
  if (name == null || benefit == null) return null;
  final icon = raw['icon'];
  return CommunityProgram(
    iconKey: icon is String ? icon : '',
    name: name,
    benefit: benefit,
  );
}

/// Accepts `{"id": "...", "en": "..."}` or a plain Indonesian string.
LocalizedText? _parseText(Object? raw) {
  if (raw is String) return raw.trim().isEmpty ? null : LocalizedText(raw);
  if (raw is! Map<String, dynamic>) return null;
  final id = raw['id'];
  if (id is! String || id.trim().isEmpty) return null;
  final en = raw['en'];
  return LocalizedText(id, en is String ? en : null);
}
