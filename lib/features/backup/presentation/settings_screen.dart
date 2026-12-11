import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants.dart';
import '../../../core/providers.dart';
import '../../../core/services/app_prefs.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/section_chrome.dart';
import '../../species/presentation/species_screen.dart';
import '../../auth/presentation/account_card.dart';
import 'appearance_card.dart';
import 'cloud_backup_card.dart';
import 'backup_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final file = await ref
          .read(backupServiceProvider)
          .createBackupFile(ref.read(repoProvider));
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: '$kAppName backup',
        text:
            'Backup of my birds and photos. Keep this ZIP file safe (Drive / WhatsApp to yourself).',
      );
      await AppPrefs.markExported(DateTime.now());
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) snack(context, 'Backup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'json'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;

    final ok = await confirm(
      context,
      title: 'Restore backup?',
      message:
          'This REPLACES all birds, pairs and eggs currently in the app with the data from the backup file.',
      okText: 'Restore',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(backupServiceProvider)
          .restoreFromFile(ref.read(repoProvider), path);
      invalidateAfterRestore(ref);
      if (mounted) snack(context, 'Backup restored.');
    } on FormatException catch (e) {
      if (mounted) snack(context, e.message);
    } catch (e) {
      if (mounted) snack(context, 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(countsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final exported = AppPrefs.lastExportAt;

    Widget tile(String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: text.titleLarge
                        ?.copyWith(color: scheme.onPrimaryContainer)),
                const SizedBox(height: 4),
                Text(label, style: muted),
              ],
            ),
          ),
        );

    String lastExport() {
      if (exported == null) return 'No export yet. Export a backup soon.';
      final days = DateTime.now().difference(exported).inDays;
      final ago = days <= 0
          ? 'today'
          : days == 1
              ? '1 day ago'
              : '$days days ago';
      return 'Last export: ${showDate(toIso(exported))} · $ago';
    }

    final items = <Widget>[
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your records live on this device', style: text.titleMedium),
            const SizedBox(height: 12),
            Icon(LucideIcons.databaseBackup, size: 40, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              'No account required. Export a backup to protect against a lost or damaged phone.',
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      Row(
        children: [
          tile('${counts?['birds'] ?? '—'}', 'birds'),
          const SizedBox(width: 12),
          tile('${counts?['pairs'] ?? '—'}', 'pairs'),
          const SizedBox(width: 12),
          tile('${counts?['eggs'] ?? '—'}', 'eggs'),
        ],
      ),
      AppNotice(warning: true, message: lastExport()),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(LucideIcons.upload, size: 20),
            label: const Text('Export Backup'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
            ),
            onPressed: _busy ? null : _import,
            icon: const Icon(LucideIcons.download, size: 20),
            label: const Text('Restore Backup'),
          ),
        ],
      ),
      const CloudBackupCard(),
      const AppearanceCard(),
      const AccountCard(),
      AppSurfaceCard(
        padding: const EdgeInsets.all(4),
        child: ListTile(
          title: const Text('Species & Mutations'),
          subtitle: const Text('Incubation and mutation lists'),
          trailing:
              Icon(LucideIcons.chevronRight, color: scheme.onSurfaceVariant),
          onTap: () => Navigator.of(context).push(
            AppMotion.fadeRoute<void>(const SpeciesScreen()),
          ),
        ),
      ),
      Text(
        '$kAppName · Version 0.1.0. Local data is available offline.',
        style: muted,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                const AppPageHeader(title: 'Backup', trailing: AppBrandMark()),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => items[i],
                  ),
                ),
              ],
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: scheme.scrim.withValues(alpha: 0.35),
                  child: const AppLoadingBody(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
