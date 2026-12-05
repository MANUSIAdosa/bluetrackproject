import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partial mock asset totals match requested badge profile', () {
    final data = jsonDecode(File('assets/mock/impact_partial.json').readAsStringSync()) as Map<String, dynamic>;
    final months = (data['months'] as List).cast<Map<String, dynamic>>();
    expect(months, hasLength(12));
    expect(months.fold<int>(0, (sum, row) => sum + (row['reports'] as int)), 3);
    expect(months.fold<int>(0, (sum, row) => sum + (row['actions'] as int)), 0);
    expect(months.fold<double>(0, (sum, row) => sum + (row['wasteKg'] as num).toDouble()), 12.5);
    expect(months.fold<int>(0, (sum, row) => sum + (row['supportAmount'] as int)), 250000);
  });
}
