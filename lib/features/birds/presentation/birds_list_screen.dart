import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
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
    await Navigator.of(context).push(
      AppMotion.fadeRoute<int>(const BirdFormScreen()),
    );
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
          .add(ErrorState(onRetry: () => ref.invalidate(birdsListProvider)));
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
          children.add(_BirdRow(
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

/// "Bird row" from the design: 64 px photo, ring + year, species, sex/age, status.
class _BirdRow extends StatelessWidget {
  final Bird bird;
  final VoidCallback onTap;

  const _BirdRow({required this.bird, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final speciesLine = [
      if (bird.speciesName != null) bird.speciesName!,
      if (bird.mutationName != null) bird.mutationName!,
    ].join(' · ');
    final detailLine = [
      if (bird.gender != 'unknown') cap(bird.gender),
      if (ageLabel(bird.hatchDate).isNotEmpty) ageLabel(bird.hatchDate),
    ].join(' · ');

    return AppSurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          BirdPhoto(bird: bird),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        bird.ringNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (bird.ringYear != null)
                      Text('${bird.ringYear}', style: muted),
                  ],
                ),
                const SizedBox(height: 3),
                if (speciesLine.isNotEmpty)
                  Text(speciesLine,
                      style: text.bodySmall?.copyWith(color: scheme.onSurface)),
                if (detailLine.isNotEmpty) Text(detailLine, style: muted),
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(text: cap(bird.status)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
