import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/disbursement.dart';

/// Public transparency data source (P07).
abstract interface class TransparencyRepository {
  Future<TransparencyOverview> loadOverview();
}

class MockTransparencyRepository implements TransparencyRepository {
  const MockTransparencyRepository({
    this.assetPath = 'assets/mock/disbursements.json',
  });

  final String assetPath;

  // Mock Fund B (platform operational) totals kept separate from Fund A
  // project disbursements.
  static const int _mockFundBTotal = 18500000;
  static const int _mockFundBAllocated = 12400000;

  @override
  Future<TransparencyOverview> loadOverview() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((e) => Disbursement.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));

    var disbursed = 0;
    var pending = 0;
    for (final item in items) {
      if (item.isDisbursed) {
        disbursed += item.amount;
      } else {
        pending += item.amount;
      }
    }

    return TransparencyOverview(
      disbursements: items,
      fundADisbursed: disbursed,
      fundAPending: pending,
      fundBTotal: _mockFundBTotal,
      fundBAllocated: _mockFundBAllocated,
    );
  }
}
