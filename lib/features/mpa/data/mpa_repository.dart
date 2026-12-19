import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/marine_protected_area.dart';

abstract interface class MpaRepository {
  Future<List<MarineProtectedArea>> load({String language = 'id'});
}

class MockMpaRepository implements MpaRepository {
  @override
  Future<List<MarineProtectedArea>> load({String language = 'id'}) async {
    final raw = await rootBundle.loadString('assets/mock/mpa.json');
    return (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map((row) => MarineProtectedArea.fromJson(row, language: language))
        .toList();
  }
}

final mpaRepositoryProvider = Provider<MpaRepository>(
  (ref) => MockMpaRepository(),
);
final areasProvider = FutureProvider.autoDispose
    .family<List<MarineProtectedArea>, String>(
      (ref, language) =>
          ref.watch(mpaRepositoryProvider).load(language: language),
    );
