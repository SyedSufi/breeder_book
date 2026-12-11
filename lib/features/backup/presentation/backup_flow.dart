import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants.dart';
import '../../../core/providers.dart';
import '../../../core/services/app_prefs.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/helpers.dart';
import 'backup_providers.dart';

/// Shared layout for the backup / restore pages: header, body, sticky actions.
class _FlowPage extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget> body;
  final List<Widget> actions;

  const _FlowPage({
    required this.title,
    required this.body,
    required this.actions,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: onBack != null,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppPageHeader(
                  title: title,
                  onBack: onBack == null ? null : () => Navigator.pop(context),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: body.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => body[i],
                  ),
                ),
                if (actions.isNotEmpty) AppStickyActions(children: actions),
              ],
            ),
          ),
        ),
      );
}

ButtonStyle _paleStyle(BuildContext context) {
  final s = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: s.primaryContainer,
    foregroundColor: s.onPrimaryContainer,
  );
}

Widget _infoCard(BuildContext context, String title, List<Widget> children) {
  final text = Theme.of(context).textTheme;
  return AppSurfaceCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleMedium),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}

Widget _progress(BuildContext context, String label, String hint,
    {double? value}) {
  final text = Theme.of(context).textTheme;
  return _infoCard(context, label, [
    const SizedBox(height: 4),
    LinearProgressIndicator(
        minHeight: 8,
        value: value,
        borderRadius: BorderRadius.circular(4)),
    const SizedBox(height: 12),
    Text(value == null ? hint : '${(value * 100).round()}% · $hint',
        style: text.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant)),
  ]);
}

Widget _countTiles(BuildContext context, int birds, int pairs, int eggs) {
  final scheme = Theme.of(context).colorScheme;
  final text = Theme.of(context).textTheme;
  Widget tile(int v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$v',
                  style: text.titleLarge
                      ?.copyWith(color: scheme.onPrimaryContainer)),
              Text(l,
                  style: text.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      );
  return Row(children: [
    tile(birds, 'birds'),
    const SizedBox(width: 12),
    tile(pairs, 'pairs'),
    const SizedBox(width: 12),
    tile(eggs, 'eggs'),
  ]);
}

// ---------------------------------------------------------------- Export

enum _ExportPhase { prepare, creating, ready, done, failed }

class ExportBackupScreen extends ConsumerStatefulWidget {
  const ExportBackupScreen({super.key});

  @override
  ConsumerState<ExportBackupScreen> createState() => _ExportBackupScreenState();
}

class _ExportBackupScreenState extends ConsumerState<ExportBackupScreen> {
  _ExportPhase _phase = _ExportPhase.prepare;
  String? _path;
  String? _error;
  double _progress0 = 0;

  Future<void> _prepare() async {
    setState(() {
      _progress0 = 0;
      _phase = _ExportPhase.creating;
    });
    try {
      final file = await ref
          .read(backupServiceProvider)
          .createBackupFile(ref.read(repoProvider), onProgress: (v) {
        if (mounted) setState(() => _progress0 = v);
      });
      if (!mounted) return;
      setState(() {
        _path = file.path;
        _phase = _ExportPhase.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _phase = _ExportPhase.failed;
      });
    }
  }

  Future<void> _share() async {
    final path = _path;
    if (path == null) return;
    try {
      await Share.shareXFiles(
        [XFile(path)],
        subject: '$kAppName backup',
        text: 'Backup of my birds and photos. Keep this ZIP file safe.',
      );
      await AppPrefs.markExported(DateTime.now());
      if (mounted) setState(() => _phase = _ExportPhase.done);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _phase = _ExportPhase.failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(countsProvider).valueOrNull;
    final summary =
        '${counts?['birds'] ?? 0} birds · ${counts?['pairs'] ?? 0} pairs · ${counts?['eggs'] ?? 0} eggs';
    final name = _path?.split('/').last;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    switch (_phase) {
      case _ExportPhase.creating:
        return _FlowPage(
          title: 'Creating Backup',
          body: [
            _progress(context, 'Adding records and photos',
                'Keep this screen open',
                value: _progress0),
            const AppNotice(
                message: 'Please keep $kAppName open until it finishes.'),
          ],
          actions: const [],
        );
      case _ExportPhase.ready:
        return _FlowPage(
          title: 'Share Backup',
          onBack: () {},
          body: [
            const AppNotice(message: 'Backup file is ready.'),
            _infoCard(context, 'Your backup is ready', [
              Text(name ?? '', style: muted),
              Text(summary, style: muted),
            ]),
          ],
          actions: [
            FilledButton.icon(
              onPressed: _share,
              icon: const Icon(LucideIcons.upload, size: 20),
              label: const Text('Share / Save to Files'),
            ),
          ],
        );
      case _ExportPhase.done:
        return _FlowPage(
          title: 'Backup Exported',
          body: [
            const AppNotice(message: 'Export completed.'),
            _infoCard(context, 'Your backup is ready', [
              Text(name ?? '', style: muted),
              Text(summary, style: muted),
              const SizedBox(height: 8),
              Text('Keep a copy in Drive or send it to yourself.',
                  style: muted),
            ]),
          ],
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        );
      case _ExportPhase.failed:
        return _FlowPage(
          title: 'Export Failed',
          onBack: () {},
          body: [
            const AppNotice(error: true, message: 'Backup could not be created.'),
            _infoCard(context, 'Your records are safe', [
              Text('Nothing was changed on this device.', style: muted),
              if (_error != null) Text(_error!, style: muted),
            ]),
          ],
          actions: [
            FilledButton(
              onPressed: _prepare,
              child: const Text('Retry export'),
            ),
            FilledButton(
              style: _paleStyle(context),
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Backup'),
            ),
          ],
        );
      case _ExportPhase.prepare:
        return _FlowPage(
          title: 'Export Backup',
          onBack: () {},
          body: [
            _infoCard(context, 'Everything needed to restore', [
              Text(summary, style: muted),
              const SizedBox(height: 8),
              const AppTagChip(label: 'Photos included'),
            ]),
            const AppNotice(
                message:
                    'The backup is a ZIP file. Share it to Drive or WhatsApp to keep it safe.'),
          ],
          actions: [
            FilledButton(
              onPressed: _prepare,
              child: const Text('Prepare Backup'),
            ),
          ],
        );
    }
  }
}

// --------------------------------------------------------------- Restore

enum _RestorePhase { intro, confirm, restoring, complete, failed }

class RestoreBackupScreen extends ConsumerStatefulWidget {
  const RestoreBackupScreen({super.key});

  @override
  ConsumerState<RestoreBackupScreen> createState() =>
      _RestoreBackupScreenState();
}

class _RestoreBackupScreenState extends ConsumerState<RestoreBackupScreen> {
  _RestorePhase _phase = _RestorePhase.intro;
  String? _path;
  BackupPreview? _preview;
  String _error = '';
  bool _newer = false;

  Future<void> _choose() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip', 'json'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    try {
      final preview = await ref.read(backupServiceProvider).inspectFile(path);
      if (!mounted) return;
      setState(() {
        _path = path;
        _preview = preview;
        _phase = _RestorePhase.confirm;
      });
    } on FormatException catch (e) {
      _fail(e.message);
    } catch (e) {
      _fail('$e');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _newer = message.toLowerCase().contains('newer');
      _phase = _RestorePhase.failed;
    });
  }

  Future<void> _restore() async {
    final path = _path;
    if (path == null) return;
    setState(() => _phase = _RestorePhase.restoring);
    try {
      await ref
          .read(backupServiceProvider)
          .restoreFromFile(ref.read(repoProvider), path);
      invalidateAfterRestore(ref);
      if (mounted) setState(() => _phase = _RestorePhase.complete);
    } on FormatException catch (e) {
      _fail(e.message);
    } catch (e) {
      _fail('$e');
    }
  }

  Future<void> _exportFirst() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ExportBackupScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(countsProvider).valueOrNull;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final p = _preview;

    switch (_phase) {
      case _RestorePhase.intro:
        return _FlowPage(
          title: 'Restore Backup',
          onBack: () {},
          body: [
            const AppNotice(
              error: true,
              message:
                  'Restoring REPLACES ALL current local data. It does not merge records.',
            ),
            _infoCard(context, 'Before restoring', [
              Text(
                  'Export your current data first if you may need it again.',
                  style: muted),
              const SizedBox(height: 12),
              FilledButton(
                style: _paleStyle(context),
                onPressed: _exportFirst,
                child: const Text('Export current data first'),
              ),
            ]),
          ],
          actions: [
            FilledButton(
              onPressed: _choose,
              child: const Text('Choose Backup File'),
            ),
            FilledButton(
              style: _paleStyle(context),
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      case _RestorePhase.confirm:
        return _FlowPage(
          title: 'Replace all local data?',
          onBack: () {},
          body: [
            _infoCard(context, 'Selected backup', [
              Text(p?.fileName ?? '', style: muted),
              if (p?.exportedAt != null)
                Text('Exported ${showDate(toIso(p!.exportedAt!))}',
                    style: muted),
              Text('${p?.birds} birds · ${p?.pairs} pairs · ${p?.eggs} eggs',
                  style: muted),
              const SizedBox(height: 8),
              AppTagChip(
                  label: p?.hasPhotos == true
                      ? 'File validated · Photos included'
                      : 'File validated'),
            ]),
            const AppNotice(
              error: true,
              message:
                  'All current birds, pairs and eggs will be replaced. This cannot be undone.',
            ),
            _infoCard(context, 'Current data to replace', [
              Text(
                  '${counts?['birds'] ?? 0} birds · ${counts?['pairs'] ?? 0} pairs · ${counts?['eggs'] ?? 0} eggs',
                  style: muted),
            ]),
          ],
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: _restore,
              child: const Text('Replace All & Restore'),
            ),
            FilledButton(
              style: _paleStyle(context),
              onPressed: _exportFirst,
              child: const Text('Export current data first'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel — keep current data'),
            ),
          ],
        );
      case _RestorePhase.restoring:
        return _FlowPage(
          title: 'Restoring Backup',
          body: [
            _progress(context, 'Validating and staging your backup',
                'Please wait'),
            const AppNotice(
                warning: true,
                message: 'Do not close the app until restore finishes.'),
          ],
          actions: const [],
        );
      case _RestorePhase.complete:
        return _FlowPage(
          title: 'Restore Complete',
          body: [
            const AppNotice(
                message: 'Backup restored. Local records were replaced.'),
            _countTiles(context, p?.birds ?? 0, p?.pairs ?? 0, p?.eggs ?? 0),
            if (p?.exportedAt != null)
              _infoCard(context,
                  'Restored from ${showDate(toIso(p!.exportedAt!))}', [
                Text(p.fileName, style: muted),
              ]),
          ],
          actions: [
            FilledButton(
              onPressed: () {
                ref.read(homeTabProvider.notifier).state = 0;
                Navigator.pop(context);
              },
              child: const Text('Open Birds'),
            ),
          ],
        );
      case _RestorePhase.failed:
        return _FlowPage(
          title: _newer ? 'Newer Backup Version' : 'Restore Failed',
          onBack: () {},
          body: [
            AppNotice(error: true, message: _error),
            _infoCard(context, 'Your records are safe', [
              Text('Nothing was changed on this device.', style: muted),
            ]),
          ],
          actions: [
            FilledButton(
              onPressed: _choose,
              child: Text(_newer ? 'Check app version' : 'Choose another file'),
            ),
            FilledButton(
              style: _paleStyle(context),
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Backup'),
            ),
          ],
        );
    }
  }
}
