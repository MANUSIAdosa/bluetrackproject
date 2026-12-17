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
  );
}
