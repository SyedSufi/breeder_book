import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/services/app_prefs.dart';
import '../../../core/services/cloud_backup_service.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/helpers.dart';
import '../../auth/presentation/auth_providers.dart';
import 'backup_providers.dart';

String _when(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${showDate(toIso(d))}, ${two(d.hour)}:${two(d.minute)}';
}

/// Settings card: manual cloud backup / restore + auto backup switch.
/// Only shown when signed in. Photos are not included yet (later release).
class CloudBackupCard extends ConsumerStatefulWidget {
  const CloudBackupCard({super.key});

  @override
  ConsumerState<CloudBackupCard> createState() => _CloudBackupCardState();
}

class _CloudBackupCardState extends ConsumerState<CloudBackupCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() body) async {
    setState(() => _busy = true);
    try {
      await body();
    } on CloudBackupException catch (e) {
      if (mounted) snack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup() => _run(() async {
        final service = ref.read(cloudBackupServiceProvider);
        final repo = ref.read(repoProvider);
        final uid = service.userId;
        // First time on this phone: never silently overwrite an existing cloud copy.
        if (uid != null && AppPrefs.cloudUserId != uid) {
          final info = await service.latest();
          if (info != null && info.birds > 0) {
            final local = (await repo.counts())['birds'] ?? 0;
            if (!mounted) return;
            final ok = await confirm(
              context,
              title: 'Replace cloud backup?',
              message:
                  'Your cloud backup (${_when(info.createdAt)}) has ${info.birds} birds. '
                  'This phone has $local birds. Backing up replaces the cloud copy with this phone\'s data.',
              okText: 'Replace',
              destructive: true,
            );
            if (!ok) return;
          }
        }
        await service.backup(repo);
        ref.invalidate(cloudInfoProvider);
        if (mounted) snack(context, 'Backed up to the cloud.');
      });

  Future<void> _restore() => _run(() async {
        final service = ref.read(cloudBackupServiceProvider);
        final info = await service.latest();
        if (info == null) {
          if (mounted) snack(context, 'There is no cloud backup yet.');
          return;
        }
        if (!mounted) return;
        final ok = await confirm(
          context,
          title: 'Restore from cloud?',
          message:
              'This REPLACES all birds, pairs and eggs on this phone with the cloud backup from ${_when(info.createdAt)} '
              '(${info.birds} birds). Photos on this phone are not changed.',
          okText: 'Restore',
          destructive: true,
        );
        if (!ok) return;
        await service.restore(ref.read(repoProvider));
        invalidateAfterRestore(ref);
        ref.invalidate(cloudInfoProvider);
        if (mounted) snack(context, 'Restored from the cloud.');
      });

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final info = ref.watch(cloudInfoProvider);
    final auto = ref.watch(autoBackupEnabledProvider);
    final status = info.when(
      loading: () => 'Checking cloud backup...',
      error: (_, __) => 'Could not check the cloud backup (offline?).',
      data: (i) => i == null
          ? 'No cloud backup yet.'
          : 'Last cloud backup: ${_when(i.createdAt)} (${i.birds} birds)',
    );

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_upload_outlined, color: scheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Text('Cloud backup',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Text(status, style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _busy ? null : _backup,
                    child: _busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Back up now'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _restore,
                    child: const Text('Restore'),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto backup'),
              subtitle: const Text(
                  'Once a day while the app is open, if your data changed. Starts after your first backup or restore.'),
              value: auto,
              onChanged: (v) async {
                ref.read(autoBackupEnabledProvider.notifier).state = v;
                await AppPrefs.setAutoBackup(v);
              },
            ),
            Text(
              'Photos are not in cloud backup yet. Use Export backup (ZIP) to keep photos safe.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
