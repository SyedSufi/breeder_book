import 'package:flutter/material.dart';
import '../../backup/presentation/backup_flow.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/bird_row.dart';
import '../../../core/widgets/helpers.dart';
import '../../species/presentation/species_providers.dart';
import 'bird_detail_screen.dart';
import 'bird_form_screen.dart';
import 'birds_filter_sheets.dart';
import 'birds_providers.dart';

class BirdsListScreen extends ConsumerStatefulWidget {
  const BirdsListScreen({super.key});

  @override
  ConsumerState<BirdsListScreen> createState() => _BirdsListScreenState();
}

class _BirdsListScreenState extends ConsumerState<BirdsListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setFilter(BirdsFilter f) =>
      ref.read(birdsFilterProvider.notifier).state = f;

  Future<void> _addBird() async {
    final id = await Navigator.of(context).push<int>(
      AppMotion.fadeRoute<int>(const BirdFormScreen()),
    );
    invalidateBirdCaches(ref);
    if (id == null || !mounted) return;
    await Navigator.of(context).push(AppMotion.fadeRoute<void>(
        BirdDetailScreen(birdId: id, justSaved: true)));
    invalidateBirdCaches(ref);
  }

  Future<void> _openFilter(BirdsFilter filter) async {
    final species = ref.read(speciesListProvider).valueOrNull ?? const [];
    final result = await showBirdFilterSheet(
      context,
      current: filter,
      species: species,
      repo: ref.read(repoProvider),
    );
    if (result != null) _setFilter(result);
  }

  Future<void> _openSort(BirdsFilter filter) async {
    final result = await showBirdSortSheet(
      context,
      sort: filter.sort,
      descending: filter.descending,
    );
    if (result != null) {
      _setFilter(
        filter.copyWith(sort: result.sort, descending: result.descending),
      );
    }
  }

  void _clearFilters(BirdsFilter filter) {
    _search.clear();
    _setFilter(filter.cleared());
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(birdsFilterProvider);
    final asyncBirds = ref.watch(birdsListProvider);
    final total = ref.watch(birdsTotalProvider).valueOrNull;
    final species = ref.watch(speciesListProvider).valueOrNull ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final birds = asyncBirds.valueOrNull;
    final loading = birds == null && asyncBirds.isLoading;
    final failed = asyncBirds.hasError && birds == null;
    final hasFilters = filter.hasFilters;
    final isEmptyApp = !hasFilters && birds != null && birds.isEmpty;

    String? speciesName(int? id) {
      for (final s in species) {
        if (s.id == id) return s.name;
      }
      return null;
    }

    Widget summaryRow() {
      final count = birds?.length ?? 0;
      final label = hasFilters
          ? '${count == 1 ? '1 result' : '$count results'} · '
              '${total ?? count} total birds'
          : (count == 1 ? '1 bird' : '$count birds');
      return Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          TextButton.icon(
            onPressed: () => _openFilter(filter),
            icon: const Icon(LucideIcons.listFilter, size: 18),
            label: const Text('Filter'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
          ),
          TextButton.icon(
            onPressed: () => _openSort(filter),
            icon: const Icon(LucideIcons.arrowUpDown, size: 18),
            label: const Text('Sort'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 40)),
          ),
        ],
      );
    }

    final children = <Widget>[];
    if (ref.watch(offlineProvider).valueOrNull == true) {
      children.add(const AppNotice(
        icon: LucideIcons.wifiOff,
        message: 'Offline · All local records and edits are available.',
      ));
    }
    if (isEmptyApp) {
      children.add(const Align(
        alignment: Alignment.centerLeft,
        child: AppTagChip(label: '0 birds'),
      ));
    }
    if (loading) {
      children.add(Text(
        'Loading local records...',
        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ));
    }
    children.add(AppSearchField(
      controller: _search,
      onChanged: (v) => _setFilter(filter.copyWith(query: v)),
    ));

    if (failed) {
      children
          .add(ErrorState(
        onRetry: () => ref.invalidate(birdsListProvider),
        onRestore: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const RestoreBackupScreen())),
      ));
    } else if (loading) {
      children.add(const AppSkeletonList());
    } else if (isEmptyApp) {
      children.addAll([
        const EmptyState(
          icon: LucideIcons.bird,
          title: 'Your first bird belongs here',
          message:
              'Add a ring number and species to begin your aviary record. You can add photos and parents later.',
        ),
        TextButton(
          onPressed: () => ref.read(homeTabProvider.notifier).state = 2,
          child: const Text('Restore an existing backup'),
        ),
        const AppNotice(
          message: 'Local records work without an account or connection.',
        ),
      ]);
    } else {
      final list = birds ?? const <Bird>[];
      children.add(summaryRow());
      if (hasFilters) {
        final chips = <Widget>[
          if (speciesName(filter.speciesId) != null)
            AppTagChip(
              label: speciesName(filter.speciesId)!,
              onRemove: () => _setFilter(filter.copyWith(clearSpecies: true)),
            ),
          if (filter.status != null)
            AppTagChip(
              label: cap(filter.status!),
              onRemove: () => _setFilter(filter.copyWith(clearStatus: true)),
            ),
          if (filter.gender != null)
            AppTagChip(
              label: cap(filter.gender!),
              onRemove: () => _setFilter(filter.copyWith(clearGender: true)),
            ),
        ];
        if (chips.isNotEmpty) {
          children.add(Wrap(spacing: 8, runSpacing: 8, children: chips));
        }
      }
      if (list.isEmpty) {
        children.add(const EmptyState(
          icon: LucideIcons.searchX,
          title: 'No matching birds',
          message: 'Try a different ring number, species or mutation.',
        ));
      } else {
        for (final b in list) {
          children.add(BirdRow(
            bird: b,
            onTap: () async {
              await Navigator.of(context).push(
                AppMotion.fadeRoute<void>(BirdDetailScreen(birdId: b.id!)),
              );
              invalidateBirdCaches(ref, birdId: b.id);
            },
          ));
        }
      }
      if (hasFilters) {
        children.add(TextButton(
          onPressed: () => _clearFilters(filter),
          child: const Text('Clear filters'),
        ));
      }
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppPageHeader(title: kAppName, trailing: AppBrandMark()),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: children.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (_, i) => children[i],
              ),
            ),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: _addBird,
                  child: const Text('+ Add Bird'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
