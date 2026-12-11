import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/section_chrome.dart';
import 'species_providers.dart';

/// Manage the species list (with incubation days) and each species' mutations.
class SpeciesScreen extends ConsumerStatefulWidget {
  const SpeciesScreen({super.key});

  @override
  ConsumerState<SpeciesScreen> createState() => _SpeciesScreenState();
}

class _SpeciesScreenState extends ConsumerState<SpeciesScreen> {
  int? _expanded;

  @override
  Widget build(BuildContext context) {
    final asyncCatalog = ref.watch(speciesCatalogProvider);
    final scheme = Theme.of(context).colorScheme;

    Widget body = asyncCatalog.when(
      loading: () => const AppLoadingBody(),
      error: (e, _) => ErrorState(onRetry: () => invalidateSpeciesCaches(ref)),
      data: (catalog) {
        if (catalog.species.isEmpty) {
          return const EmptyState(
            icon: LucideIcons.bird,
            title: 'No species yet',
            message: 'Tap "+ Add Species" to add one.',
          );
        }
        final open = catalog.species.firstWhere(
          (s) => s.id == _expanded,
          orElse: () => catalog.species.first,
        );
        final others = catalog.species.where((s) => s.id != open.id).toList();
        final items = <Widget>[
          _ExpandedSpecies(
            species: open,
            mutations:
                catalog.mutations.where((m) => m.speciesId == open.id).toList(),
          ),
          if (others.isNotEmpty)
            AppSurfaceCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (final s in others)
                    ListTile(
                      title: Text(s.name),
                      subtitle: Text('${s.incubationDays} days · '
                          '${catalog.mutations.where((m) => m.speciesId == s.id).length} mutations · Expand'),
                      trailing: Icon(LucideIcons.chevronRight,
                          color: scheme.onSurfaceVariant),
                      onTap: () => setState(() => _expanded = s.id),
                    ),
                ],
              ),
            ),
          const AppNotice(
            message:
                'Incubation values are editable sample defaults, not guarantees. Species in use cannot be deleted.',
          ),
        ];
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (_, i) => items[i],
        );
      },
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Species & Mutations',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(child: body),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: () async {
                    final id =
                        await addSpeciesSheet(context, ref.read(repoProvider));
                    invalidateSpeciesCaches(ref);
                    if (id != null && mounted) setState(() => _expanded = id);
                  },
                  child: const Text('+ Add Species'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedSpecies extends ConsumerWidget {
  final Species species;
  final List<Mutation> mutations;

  const _ExpandedSpecies({required this.species, required this.mutations});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = species;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final repo = ref.read(repoProvider);

    Future<void> addMutation() async {
      final name = await promptText(context,
          title: 'New mutation for ${s.name}', label: 'Mutation name');
      if (name == null) return;
      await repo.addMutation(s.id!, name);
      invalidateSpeciesCaches(ref);
    }

    Future<void> deleteMutation(Mutation m) async {
      if (await repo.mutationInUse(m.id!)) {
        if (context.mounted) {
          await showInfoSheet(context,
              title: 'Cannot delete ${m.name}',
              message:
                  'Birds still use this mutation. Change those birds first.');
        }
        return;
      }
      if (!context.mounted) return;
      final ok = await confirm(
        context,
        title: 'Delete ${m.name}?',
        message: 'The mutation will be removed from ${s.name}.',
        okText: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await repo.deleteMutation(m.id!);
      invalidateSpeciesCaches(ref);
    }

    Future<void> editIncubation() async {
      final days = await showAppSheet<int>(
        context,
        builder: (_) => _IncubationSheet(species: s),
      );
      if (days == null) return;
      await repo.updateSpecies(s.id!, s.name, days);
      invalidateSpeciesCaches(ref);
    }

    Future<void> deleteSpecies(bool inUse) async {
      if (inUse) {
        await showInfoSheet(context,
            title: 'Cannot delete ${s.name}',
            message:
                'Birds still use this species, so it is protected. Move or remove those birds first.');
        return;
      }
      final ok = await confirm(
        context,
        title: 'Delete ${s.name}?',
        message: 'The species and its mutations will be removed.',
        okText: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await repo.deleteSpecies(s.id!);
      invalidateSpeciesCaches(ref);
    }

    Widget row(String title, String? sub, Widget trailing, VoidCallback onTap,
        {Color? titleColor}) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: text.titleSmall?.copyWith(color: titleColor)),
        subtitle: sub == null ? null : Text(sub),
        trailing: trailing,
        onTap: onTap,
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<List<Object>>(
        future: Future.wait<Object>([
          repo.birds(speciesId: s.id).then((l) => l.length),
        ]),
        builder: (context, snap) {
          final birds = (snap.data?.first as int?) ?? 0;
          final inUse = birds > 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s.name} · expanded', style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                '${s.incubationDays} incubation days · '
                '${birds == 1 ? '1 bird' : '$birds birds'} in use',
                style:
                    text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: AppTagChip(label: 'Expanded'),
              ),
              const SizedBox(height: 8),
              for (final m in mutations)
                FutureBuilder<List<String>>(
                  future: repo.mutationBirdRings(m.id!),
                  builder: (_, snap) {
                    final rings = snap.data ?? const <String>[];
                    final sub = rings.isEmpty
                        ? 'No birds using this value'
                        : 'Used by ${rings.length > 2 ? '${rings.take(2).join(', ')} +${rings.length - 2}' : rings.join(' and ')}';
                    return row(
                      m.name,
                      sub,
                      Icon(LucideIcons.trash2,
                          size: 20, color: scheme.onSurfaceVariant),
                      () => deleteMutation(m),
                    );
                  },
                ),
              row(
                'Add Mutation',
                null,
                Icon(LucideIcons.plus, color: scheme.onSurfaceVariant),
                addMutation,
              ),
              row(
                'Edit incubation days',
                '${s.incubationDays} days',
                Icon(LucideIcons.chevronRight, color: scheme.onSurfaceVariant),
                editIncubation,
              ),
              row(
                'Delete Species',
                inUse ? 'Blocked: species is in use' : 'Removes the species',
                Icon(inUse ? LucideIcons.lock : LucideIcons.trash2,
                    size: 20, color: scheme.onSurfaceVariant),
                () => deleteSpecies(inUse),
                titleColor: inUse ? null : scheme.error,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Edit Incubation": validated days field + note about existing eggs.
class _IncubationSheet extends StatefulWidget {
  final Species species;

  const _IncubationSheet({required this.species});

  @override
  State<_IncubationSheet> createState() => _IncubationSheetState();
}

class _IncubationSheetState extends State<_IncubationSheet> {
  late final TextEditingController _ctrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: '${widget.species.incubationDays}');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final days = int.tryParse(_ctrl.text.trim());
    if (days == null || days < 5 || days > 60) {
      setState(() => _error = 'Enter a whole number from 5 to 60');
      return;
    }
    Navigator.pop(context, days);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Edit Incubation', style: text.titleLarge),
        const SizedBox(height: 4),
        Text(widget.species.name,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Incubation days *',
            helperText:
                'Positive whole number of days. Controls computed expected hatch dates.',
            errorText: _error,
            floatingLabelBehavior: FloatingLabelBehavior.always,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        const AppNotice(
          warning: true,
          message:
              'Expected hatch dates are calculated from this value, so existing eggs of this species will show updated dates.',
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: const Text('Save Days')),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
