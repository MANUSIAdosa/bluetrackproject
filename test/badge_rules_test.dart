import 'package:flutter_test/flutter_test.dart';
import 'package:blue_track/features/impact/domain/badge_rules.dart';

void main() {
  group('contributionBadgeRules thresholds', () {
    test('zero reports and actions', () {
      final badges = contributionBadgeRules(reports: 0, actions: 0);
      expect(badges.map((badge) => badge.unlocked), [false, false, false]);
    });
    test('first report threshold', () {
      expect(
        contributionBadgeRules(reports: 1, actions: 0).first.unlocked,
        isTrue,
      );
    });
    test('four reports do not unlock five-report badge', () {
      expect(
        contributionBadgeRules(reports: 4, actions: 0)[1].unlocked,
        isFalse,
      );
    });
    test('five reports unlock five-report badge', () {
      expect(
        contributionBadgeRules(reports: 5, actions: 0)[1].unlocked,
        isTrue,
      );
    });
    test('one action unlocks participation badge', () {
      expect(
        contributionBadgeRules(reports: 0, actions: 1).last.unlocked,
        isTrue,
      );
    });
  });
}
