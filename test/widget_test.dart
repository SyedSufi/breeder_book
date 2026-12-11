import 'package:breeder_book/core/theme/theme_mode_pref.dart';
import 'package:breeder_book/core/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ageText formats days, months and years', () {
    expect(ageText('2026-03-01', now: DateTime(2026, 3, 21)), '20d');
    expect(ageText('2026-01-10', now: DateTime(2026, 6, 15)), '5m');
    expect(ageText('2024-01-01', now: DateTime(2026, 3, 15)), '2y 2m');
    expect(ageText(null), '');
  });

  test('showDate formats ISO dates', () {
    expect(showDate('2024-03-05'), '5 Mar 2024');
    expect(showDate(null), '-');
  });

  test('hatchRatePercent handles empty and rounds', () {
    expect(hatchRatePercent(0, 0), isNull);
    expect(hatchRatePercent(2, 3), 67);
    expect(hatchRatePercent(4, 4), 100);
  });

  test('isDueSoon flags eggs within 3 days or overdue', () {
    final now = DateTime(2026, 3, 10, 15);
    expect(isDueSoon('2026-03-13', now: now), isTrue);
    expect(isDueSoon('2026-03-14', now: now), isFalse);
    expect(isDueSoon('2026-03-08', now: now), isTrue);
    expect(isDueSoon(null, now: now), isFalse);
    expect(daysUntil('2026-03-10', now: now), 0);
  });

  test('isValidEmail accepts normal emails only', () {
    expect(isValidEmail('a@b.com'), isTrue);
    expect(isValidEmail(' ali@birds.pk '), isTrue);
    expect(isValidEmail('no-at.com'), isFalse);
    expect(isValidEmail('a@b'), isFalse);
    expect(isValidEmail(''), isFalse);
  });

  test('theme mode names round-trip; unknown means system', () {
    for (final m in ThemeMode.values) {
      expect(themeModeFromName(themeModeName(m)), m);
    }
    expect(themeModeFromName(null), ThemeMode.system);
    expect(themeModeFromName('purple'), ThemeMode.system);
  });

  test('ageLabel matches the design wording', () {
    final now = DateTime(2026, 10, 16);
    expect(ageLabel('2026-10-01', now: now), '15 d');
    expect(ageLabel('2026-01-12', now: now), '9 mo 4 d');
    expect(ageLabel('2026-03-16', now: now), '7 mo');
    expect(ageLabel('2025-08-16', now: now), '1 yr 2 mo');
    expect(ageLabel('2024-10-16', now: now), '2 yr');
    expect(ageLabel(null, now: now), '');
  });
}
