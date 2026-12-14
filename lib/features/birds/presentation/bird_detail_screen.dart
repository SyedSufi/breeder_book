import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/services/photo_store.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/bird_row.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/section_chrome.dart';
import 'bird_form_screen.dart';
import 'birds_providers.dart';
import 'pedigree_tree.dart';

class BirdDetailScreen extends ConsumerWidget {
  final int birdId;

  /// Shows the "Bird saved on this device." banner (right after Add Bird).
  final bool justSaved;

  const BirdDetailScreen(
      {super.key, required this.birdId, this.justSaved = false});

  Widget _shell(BuildContext context, Widget body) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppPageHeader(
                title: 'Bird details',
                onBack: () => Navigator.maybePop(context),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncBird = ref.watch(birdProvider(birdId));
    final asyncChildren = ref.watch(birdChildrenProvider(birdId));
    final tree = ref.watch(birdPedigreeProvider(birdId)).valueOrNull;

    return asyncBird.when(
      loading: () => _shell(context, const AppLoadingBody()),
      error: (e, _) => _shell(
        context,
        ErrorState(onRetry: () => invalidateBirdCaches(ref, birdId: birdId)),
      ),
      data: (b) {
        if (b == null) {
          return _shell(
            context,
            const EmptyState(
              icon: LucideIcons.bird,
              title: 'Bird not found',
              message: 'This record is no longer on this phone.',
            ),
          );
        }
        final children = asyncChildren.valueOrNull ?? const <Bird>[];
        return _DetailBody(
          bird: b,
          justSaved: justSaved,
          children: children,
          father: tree?.father,
          mother: tree?.mother,
          onChanged: () => invalidateBirdCaches(ref, birdId: birdId),
        );
      },
    );
  }
}

class _DetailBody extends ConsumerWidget {
  final Bird bird;
  final bool justSaved;
  final List<Bird> children;
  final PedNode? father;
  final PedNode? mother;
  final VoidCallback onChanged;

  const _DetailBody({
    required this.bird,
    required this.justSaved,
    required this.children,
    required this.father,
    required this.mother,
    required this.onChanged,
  });

  Future<void> _open(BuildContext context, int id) async {
    await Navigator.of(context).push(
      AppMotion.fadeRoute<void>(BirdDetailScreen(birdId: id)),
    );
    onChanged();
  }

  Future<void> _edit(BuildContext context) async {
    await Navigator.of(context).push(
      AppMotion.fadeRoute<int>(BirdFormScreen(bird: bird)),
    );
    onChanged();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(
      context,
      title: 'Delete bird?',
      message:
          'Delete ${bird.label}? Its chicks keep this ring number as their parent text. This cannot be undone.',
      okText: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(repoProvider).deleteBird(bird.id!);
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = bird;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final subtitle = [
      if (b.speciesName != null) b.speciesName!,
      if (b.mutationName != null) b.mutationName!,
      if (b.gender != 'unknown') cap(b.gender),
    ].join(' · ');
    final age = ageLabel(b.hatchDate);

    final items = <Widget>[
      if (justSaved)
        const AppNotice(
          icon: LucideIcons.circleCheck,
          message: 'Bird saved on this device.',
        ),
      _Photo(bird: b),
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              b.ringYearLabel,
              style: text.headlineMedium?.copyWith(fontSize: 28),
            ),
          ),
          StatusChip(text: cap(b.status), color: birdStatusColor(b.status)),
        ],
      ),
      if (children.isNotEmpty)
        const Align(
          alignment: Alignment.centerLeft,
          child: AppTagChip(label: 'Registered ancestor'),
        ),
      if (subtitle.isNotEmpty) Text(subtitle, style: text.bodyMedium),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Tile(
              value: age.isEmpty ? '—' : age,
              label: age.isEmpty ? 'age' : 'age on ${shortDay(DateTime.now())}',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: _Tile(value: b.cage ?? '—', label: 'cage')),
          const SizedBox(width: 12),
          Expanded(
              child: _Tile(value: '${children.length}', label: 'offspring')),
        ],
      ),
      AppSurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Life record', style: text.titleMedium),
            const SizedBox(height: 16),
            _RecordRow(
              title: 'Hatched',
              value: showDate(b.hatchDate),
              trailing: LucideIcons.calendar,
            ),
            const SizedBox(height: 16),
            _parentRow(context, 'Father', father, b.fatherRingNo),
            const SizedBox(height: 16),
            _parentRow(context, 'Mother', mother, b.motherRingNo),
          ],
        ),
      ),
      Text('Pedigree · 3 generations', style: text.titleMedium),
      PedigreeTree(
          root: b,
          onOpen: (o) {
            if (o.id != b.id) _open(context, o.id!);
          }),
      Text(
        'Tap a registered ancestor to open its detail. “?” = unknown; “Not in list” = manually entered parent.',
        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      Text('Offspring', style: text.titleMedium),
      if (children.isEmpty)
        const AppSurfaceCard(
          child: EmptyState(
            icon: LucideIcons.egg,
            title: 'No offspring recorded',
            message:
                'Linked chicks will appear here after they are saved from a breeding egg.',
          ),
        ),
      for (final c in children)
        BirdRow(bird: c, onTap: () => _open(context, c.id!)),
      if ((b.notes ?? '').isNotEmpty)
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notes', style: text.titleMedium),
              const SizedBox(height: 12),
              Text(b.notes!,
                  style: text.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      TextButton(
        onPressed: () => _delete(context, ref),
        child: const Text('Delete bird'),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Bird details',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (_, i) => items[i],
              ),
            ),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: () => _edit(context),
                  child: const Text('Edit bird'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _parentRow(
      BuildContext context, String role, PedNode? n, String? manual) {
    final p = n?.bird;
    final ring = (n?.ringText ?? manual ?? '').trim();
    final String value;
    if (p != null) {
      value = '${p.ringYearLabel} · registered';
    } else if (ring.isNotEmpty) {
      value = '$ring · not in list';
    } else {
      value = 'Unknown';
    }
    return _RecordRow(
      title: role,
      value: value,
      trailing: p == null ? null : LucideIcons.chevronRight,
      onTap: p == null ? null : () => _open(context, p.id!),
    );
  }
}

class _Photo extends StatelessWidget {
  final Bird bird;

  const _Photo({required this.bird});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final has = PhotoStore.exists(bird.photoFile);
    return Hero(
      tag: 'bird-avatar-${bird.id}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 360 / 252,
          child: has
              ? Image.file(File(PhotoStore.pathOf(bird.photoFile!)),
                  fit: BoxFit.cover)
              : Container(
                  color: scheme.primaryContainer,
                  child:
                      Icon(LucideIcons.bird, size: 72, color: scheme.primary),
                ),
        ),
      ),
    );
  }
}

/// Pale metric tile: big value + small caption.
class _Tile extends StatelessWidget {
  final String value;
  final String label;

  const _Tile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  final String title;
  final String value;
  final IconData? trailing;
  final VoidCallback? onTap;

  const _RecordRow({
    required this.title,
    required this.value,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: 4),
                Text(value,
                    style: text.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          if (trailing != null)
            Icon(trailing, size: 20, color: scheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
