import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/config/app_config.dart';
import '../domain/disbursement.dart';

/// Holds session-scoped Fund B (Kantong B) platform contributions so
/// returning to [TransparencyPage] immediately reflects the new total.
class PlatformDonationStore {
  PlatformDonationStore._();

  static final PlatformDonationStore instance = PlatformDonationStore._();

  int _totalAdded = 0;

  int get totalAdded => _totalAdded;

  // Keep rupiah totals exact on Flutter web as well as native platforms.
  bool canRecord(int amount) =>
      amount >= AppConfig.minDonationAmount &&
      amount <=
          AppConfig.maxRupiahTotal - AppConfig.mockFundBTotal - _totalAdded;

  void recordContribution(int amount) {
    if (!canRecord(amount)) throw ArgumentError.value(amount);
    _totalAdded += amount;
  }

  void reset() => _totalAdded = 0;
}

/// Public transparency data source (P07).
abstract interface class TransparencyRepository {
  Future<TransparencyOverview> loadOverview();
}

class MockTransparencyRepository implements TransparencyRepository {
  const MockTransparencyRepository({
    this.assetPath = 'assets/mock/disbursements.json',
  });

  final String assetPath;

  @override
  Future<TransparencyOverview> loadOverview() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as List<dynamic>;
    final items =
        decoded
            .map((e) => Disbursement.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.dueDate.compareTo(a.dueDate));

    var disbursed = 0;
    var pending = 0;
    final ids = <String>{};
    for (final item in items) {
      if (!ids.add(item.id)) {
        throw const FormatException('Duplicate disbursement');
      }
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
      fundBTotal:
          AppConfig.mockFundBTotal + PlatformDonationStore.instance.totalAdded,
      fundBAllocated: AppConfig.mockFundBAllocated,
    );
  }
}
