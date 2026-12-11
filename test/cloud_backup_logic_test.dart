import 'package:breeder_book/core/services/cloud_backup_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tables = <String, List<Map<String, Object?>>>{
    'species': [
      {'id': 1, 'name': 'Budgerigar', 'incubation_days': 18},
    ],
    'birds': [
      {'id': 7, 'ring_no': 'B100', 'father_id': null, 'photo_file': null},
    ],
  };

  test('payload has app tag, schema and tables', () {
    final p = buildBackupPayload(tables, schema: 4, now: DateTime(2026, 1, 2));
    expect(p['app'], 'birdsrecord_backup');
    expect(p['schema'], 4);
    expect(p['tables'], tables);
  });

  test('fingerprint is stable and changes with data', () {
    final a = dataFingerprint(tables);
    expect(dataFingerprint(tables), a);
    expect(a.length, 16);
    final changed = {
      ...tables,
      'birds': [
        {'id': 7, 'ring_no': 'B101', 'father_id': null, 'photo_file': null},
      ],
    };
    expect(dataFingerprint(changed), isNot(a));
  });

  test('cloud rows map back to local rows', () {
    final local = localTablesFromCloud({
      'species': [
        {
          'user_id': 'u1',
          'local_id': 3,
          'name': 'Canary',
          'incubation_days': 13,
        },
      ],
    });
    expect(local['species'], [
      {'id': 3, 'name': 'Canary', 'incubation_days': 13},
    ]);
  });

  group('shouldAutoBackup', () {
    final now = DateTime(2026, 6, 10, 12);
    bool run({
      bool enabled = true,
      String? signedIn = 'u1',
      String? linked = 'u1',
      DateTime? last,
      String? lastFp = 'old',
      String fp = 'new',
    }) =>
        shouldAutoBackup(
          enabled: enabled,
          signedInUserId: signedIn,
          linkedUserId: linked,
          lastBackupAt: last,
          lastFingerprint: lastFp,
          currentFingerprint: fp,
          now: now,
        );

    test('runs when linked, changed and 24h passed', () {
      expect(run(last: now.subtract(const Duration(hours: 25))), isTrue);
    });
    test('never runs when off or signed out', () {
      expect(run(enabled: false), isFalse);
      expect(run(signedIn: null), isFalse);
    });
    test('fresh install / other account can never overwrite cloud', () {
      expect(run(linked: null), isFalse);
      expect(run(linked: 'someone-else'), isFalse);
    });
    test('skips when nothing changed or backed up recently', () {
      expect(run(lastFp: 'new'), isFalse);
      expect(run(last: now.subtract(const Duration(hours: 3))), isFalse);
    });
  });
}
