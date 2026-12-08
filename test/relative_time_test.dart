import 'package:flutter_test/flutter_test.dart';
import 'package:lemmit/core/utils/relative_time.dart';

void main() {
  group('RelativeTime', () {
    final now = DateTime(2026, 6, 15, 12, 0);

    test('short', () {
      expect(
          RelativeTime.short(now.subtract(const Duration(seconds: 20)),
              now: now),
          'now');
      expect(
          RelativeTime.short(now.subtract(const Duration(minutes: 5)),
              now: now),
          '5m');
      expect(
          RelativeTime.short(now.subtract(const Duration(hours: 3)), now: now),
          '3h');
      expect(
          RelativeTime.short(now.subtract(const Duration(days: 4)), now: now),
          '4d');
      expect(
          RelativeTime.short(now.subtract(const Duration(days: 65)), now: now),
          '2mo');
      expect(
          RelativeTime.short(now.subtract(const Duration(days: 400)), now: now),
          '1y');
      expect(RelativeTime.short(null), '');
    });

    test('long', () {
      expect(
          RelativeTime.long(now.subtract(const Duration(minutes: 1)), now: now),
          '1 minute ago');
      expect(
          RelativeTime.long(now.subtract(const Duration(hours: 2)), now: now),
          '2 hours ago');
      expect(RelativeTime.long(now.subtract(const Duration(days: 1)), now: now),
          '1 day ago');
      expect(
          RelativeTime.long(now.subtract(const Duration(days: 31)), now: now),
          '1 month ago');
      expect(
          RelativeTime.long(now.subtract(const Duration(days: 365)), now: now),
          '1 year ago');
    });

    test('compactCount', () {
      expect(RelativeTime.compactCount(0), '0');
      expect(RelativeTime.compactCount(999), '999');
      expect(RelativeTime.compactCount(1500), '1.5k');
      expect(RelativeTime.compactCount(12000), '12k');
      expect(RelativeTime.compactCount(2300000), '2.3m');
    });
  });
}
