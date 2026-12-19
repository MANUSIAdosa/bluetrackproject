import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/restoration_program.dart';

abstract interface class RestorationRepository {
  Future<List<RestorationProgram>> load();
}

class MockRestorationRepository implements RestorationRepository {
  @override
  Future<List<RestorationProgram>> load() async {
    final list = jsonDecode(
      await rootBundle.loadString('assets/mock/restoration.json'),
    ) as List;
    return list.map((j) => RestorationProgram.fromJson(j)).toList();
  }
}

final restorationRepositoryProvider = Provider<RestorationRepository>(
  (_) => MockRestorationRepository(),
);
final programsProvider = FutureProvider(
  (ref) => ref.watch(restorationRepositoryProvider).load(),
);
