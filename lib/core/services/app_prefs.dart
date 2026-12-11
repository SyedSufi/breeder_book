import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Tiny on-device settings file (no extra dependency). Holds only cloud-backup
/// bookkeeping, never user records.
class AppPrefs {
  AppPrefs._();

  static File? _file;
  static Map<String, Object?> _data = {};

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File(p.join(dir.path, 'app_prefs.json'));
    try {
      if (await _file!.exists()) {
        final decoded = jsonDecode(await _file!.readAsString());
        if (decoded is Map) _data = Map<String, Object?>.from(decoded);
      }
    } catch (_) {
      _data = {}; // corrupt file: start clean, it only holds bookkeeping
    }
  }

  static Future<void> _save() async {
    try {
      await _file?.writeAsString(jsonEncode(_data), flush: true);
    } catch (_) {}
  }

  /// 'system' (default), 'light' or 'dark'.
  static String? get themeMode => _data['theme_mode'] as String?;

  static DateTime? get lastExportAt =>
      DateTime.tryParse((_data['last_export_at'] as String?) ?? '');

  static bool get autoBackup => _data['auto_backup'] == true;
  static String? get cloudUserId => _data['cloud_user_id'] as String?;
  static String? get lastFingerprint => _data['last_fingerprint'] as String?;
  static DateTime? get lastBackupAt =>
      DateTime.tryParse((_data['last_backup_at'] as String?) ?? '');

  static Future<void> setThemeMode(String name) async {
    _data['theme_mode'] = name;
    await _save();
  }

  static Future<void> markExported(DateTime at) async {
    _data['last_export_at'] = at.toIso8601String();
    await _save();
  }

  static Future<void> setAutoBackup(bool v) async {
    _data['auto_backup'] = v;
    await _save();
  }

  /// Marks this phone as linked to [userId] after a successful backup/restore.
  static Future<void> markSynced({
    required String userId,
    required String fingerprint,
    required DateTime at,
  }) async {
    _data['cloud_user_id'] = userId;
    _data['last_fingerprint'] = fingerprint;
    _data['last_backup_at'] = at.toIso8601String();
    await _save();
  }
}
