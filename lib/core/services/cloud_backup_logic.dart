import 'dart:convert';

import '../constants.dart';

// Pure Dart (no Flutter / Supabase imports) so it is easy to unit test.

/// Same JSON shape as file backups, sent to the `replace_user_backup` RPC.
Map<String, Object?> buildBackupPayload(
  Map<String, List<Map<String, Object?>>> tables, {
  required int schema,
  DateTime? now,
}) =>
    {
      'app': kBackupTag,
      'schema': schema,
      'exported_at': (now ?? DateTime.now()).toIso8601String(),
      'tables': tables,
    };

/// Stable 64-bit FNV-1a hash (hex) of the table data. Used to tell whether the
/// data changed since the last upload (String.hashCode is not stable between runs).
String dataFingerprint(Map<String, List<Map<String, Object?>>> tables) {
  var h = 0xcbf29ce484222325;
  for (final b in utf8.encode(jsonEncode(tables))) {
    h ^= b;
    h *= 0x100000001b3;
  }
  return h.toUnsigned(64).toRadixString(16).padLeft(16, '0');
}

/// Cloud rows -> local rows: `local_id` becomes `id`, `user_id` is dropped.
Map<String, dynamic> localTablesFromCloud(
  Map<String, List<Map<String, dynamic>>> cloud,
) {
  return {
    for (final e in cloud.entries)
      e.key: [
        for (final row in e.value)
          {
            for (final c in row.entries)
              if (c.key == 'local_id')
                'id': c.value
              else if (c.key != 'user_id')
                c.key: c.value,
          },
      ],
  };
}

/// Auto backup rule. Runs only while the app is open (see design note).
///  * must be switched on and signed in,
///  * this phone must be linked to THIS account (first manual backup/restore
///    done), so a fresh install can never overwrite an existing cloud backup,
///  * data changed since the last upload,
///  * at least [minGap] since the last successful upload.
bool shouldAutoBackup({
  required bool enabled,
  required String? signedInUserId,
  required String? linkedUserId,
  required DateTime? lastBackupAt,
  required String? lastFingerprint,
  required String currentFingerprint,
  required DateTime now,
  Duration minGap = const Duration(hours: 24),
}) {
  if (!enabled || signedInUserId == null) return false;
  if (linkedUserId != signedInUserId) return false;
  if (lastFingerprint == currentFingerprint) return false;
  if (lastBackupAt != null && now.difference(lastBackupAt) < minGap) {
    return false;
  }
  return true;
}
