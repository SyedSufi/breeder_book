import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../auth/auth_config.dart';
import '../db/database.dart';
import '../db/repository.dart';
import 'app_prefs.dart';
import 'cloud_backup_logic.dart';

/// Message is safe to show to the user.
class CloudBackupException implements Exception {
  final String message;
  const CloudBackupException(this.message);

  @override
  String toString() => message;
}

class CloudBackupInfo {
  final DateTime createdAt;
  final int schemaVersion;
  final Map<String, int> counts;

  const CloudBackupInfo({
    required this.createdAt,
    required this.schemaVersion,
    required this.counts,
  });

  int get birds => counts['birds'] ?? 0;
}

/// One-way cloud backup (database only; photos come in a later release).
/// See docs/cloud_backup_design.md. SQL lives in supabase/schema.sql.
class CloudBackupService {
  static const _pageSize = 1000; // PostgREST returns at most 1000 rows
  static const _offline =
      'Could not reach the server. Check your internet and try again. Your data on this phone is safe.';

  sb.SupabaseClient? get _client {
    if (!isAuthConfigured) return null;
    try {
      return sb.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get userId => _client?.auth.currentUser?.id;

  Future<T> _guard<T>(Future<T> Function(sb.SupabaseClient c) body) async {
    final c = _client;
    if (c == null || c.auth.currentUser == null) {
      throw const CloudBackupException('Please sign in first.');
    }
    try {
      return await body(c);
    } on CloudBackupException {
      rethrow;
    } on sb.PostgrestException catch (e) {
      final notSetUp = e.code == 'PGRST202' ||
          e.code == '42P01' ||
          e.code == 'PGRST205' ||
          e.message.toLowerCase().contains('could not find');
      throw CloudBackupException(notSetUp
          ? 'Cloud backup is not set up on the server yet.'
          : 'Server error: ${e.message}');
    } on sb.AuthException {
      throw const CloudBackupException(
          'Your session expired or the network is down. Sign in again.');
    } catch (_) {
      throw const CloudBackupException(_offline);
    }
  }

  /// Latest backup on the server, or null if there is none.
  Future<CloudBackupInfo?> latest() => _guard((c) async {
        final row = await c
            .from('backup_runs')
            .select()
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (row == null) return null;
        final rawCounts = row['counts'];
        return CloudBackupInfo(
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
          schemaVersion: row['schema_version'] as int,
          counts: rawCounts is Map
              ? {
                  for (final e in rawCounts.entries)
                    e.key as String: (e.value as num).toInt(),
                }
              : const {},
        );
      });

  /// Replaces the cloud copy with this phone's data (one transaction on the server).
  Future<DateTime> backup(Repo repo) => _guard((c) async {
        final uid = c.auth.currentUser!.id;
        final tables = await repo.dumpAll();
        await c.rpc('replace_user_backup', params: {
          'payload': buildBackupPayload(
            tables,
            schema: AppDatabase.schemaVersion,
          ),
        });
        final now = DateTime.now();
        await AppPrefs.markSynced(
          userId: uid,
          fingerprint: dataFingerprint(tables),
          at: now,
        );
        return now;
      });

  /// Replaces ALL data on this phone with the cloud copy.
  Future<void> restore(Repo repo) => _guard((c) async {
        final uid = c.auth.currentUser!.id;
        final info = await latest();
        if (info == null) {
          throw const CloudBackupException('There is no cloud backup yet.');
        }
        if (info.schemaVersion > AppDatabase.schemaVersion) {
          throw const CloudBackupException(
              'This backup is from a newer version of the app. Please update the app first.');
        }

        final cloud = <String, List<Map<String, dynamic>>>{};
        for (final t in Repo.backupTables) {
          final rows = <Map<String, dynamic>>[];
          for (var from = 0;; from += _pageSize) {
            final page = await c
                .from(t)
                .select()
                .order('local_id')
                .range(from, from + _pageSize - 1);
            rows.addAll(List<Map<String, dynamic>>.from(page));
            if (page.length < _pageSize) break;
          }
          // Refuse a partial download BEFORE touching local data.
          final expected = info.counts[t];
          if (expected != null && expected != rows.length) {
            throw const CloudBackupException(
                'The cloud backup looks incomplete. Nothing was changed on this phone.');
          }
          cloud[t] = rows;
        }

        await repo.restoreAll(localTablesFromCloud(cloud));
        await AppPrefs.markSynced(
          userId: uid,
          fingerprint: dataFingerprint(await repo.dumpAll()),
          at: DateTime.now(),
        );
      });

  /// Backup only if the rules in [shouldAutoBackup] allow it. Never throws.
  Future<bool> autoBackupIfNeeded(Repo repo) async {
    try {
      final uid = userId;
      if (uid == null) return false;
      final tables = await repo.dumpAll();
      final ok = shouldAutoBackup(
        enabled: AppPrefs.autoBackup,
        signedInUserId: uid,
        linkedUserId: AppPrefs.cloudUserId,
        lastBackupAt: AppPrefs.lastBackupAt,
        lastFingerprint: AppPrefs.lastFingerprint,
        currentFingerprint: dataFingerprint(tables),
        now: DateTime.now(),
      );
      if (!ok) return false;
      await backup(repo);
      return true;
    } catch (_) {
      return false; // offline / server down: try again next time
    }
  }
}
