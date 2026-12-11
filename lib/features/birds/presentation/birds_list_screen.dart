import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/pill_chrome.dart';
import '../../../core/widgets/section_chrome.dart';
import 'bird_detail_screen.dart';
import 'bird_form_screen.dart';
import 'birds_providers.dart';

class BirdsListScreen extends ConsumerWidget {
  const BirdsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(birdsFilterProvider);
    final asyncBirds = ref.watch(birdsListProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My Birds')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: kFabNavClearance),
        child: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.of(context).push(
              AppMotion.fadeRoute<int>(const BirdFormScreen()),
            );
            invalidateBirdCaches(ref);
          },
          icon: const Icon(Icons.add),
          label: const Text('Add bird'),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: PillSearchField(
              hintText: 'Search ...',
              onChanged: (v) {
                ref.read(birdsFilterProvider.notifier).state =
                    filter.copyWith(query: v);
              },
            ),
          ),
          PillFilterBar(
            selectedId: filter.status,
            onSelected: (id) {
              if (id == null) {
                ref.read(birdsFilterProvider.notifier).state =
                    filter.copyWith(clearStatus: true);
              } else {
                ref.read(birdsFilterProvider.notifier).state =
                    filter.copyWith(status: id);
              }
            },
            options: [
              const PillFilterOption(id: null, label: 'All'),
              for (final s in kBirdStatuses)
                PillFilterOption(id: s, label: cap(s)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    asyncBirds.maybeWhen(
                      data: (l) =>
                          l.length == 1 ? '1 bird' : '${l.length} birds',
                      orElse: () => '',
                    ),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    final v = await showOptionSheet<String>(
                      context,
                      title: 'Sort birds',
                      selected: filter.sort,
                      options: [
                        for (final e in kBirdSortLabels.entries)
                          SheetOption<String>(value: e.key, label: e.value),
                      ],
                    );
                    if (v != null) {
                      ref.read(birdsFilterProvider.notifier).state =
                          filter.copyWith(sort: v);
                    }
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sort, size: 20, color: scheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          kBirdSortLabels[filter.sort] ?? 'Sort',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: asyncBirds.when(
              loading: () => const AppLoadingBody(),
              error: (e, _) =>
                  ErrorState(onRetry: () => ref.invalidate(birdsListProvider)),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.pets,
                    message: filter.query.isEmpty && filter.status == null
                        ? 'No birds yet.\nTap "Add bird" to save your first bird.'
                        : 'No birds match your search.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    kFloatingNavClearance + 56,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final b = list[i];
                    return StaggeredListItem(
                      index: i,
                      child: AppSurfaceCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        onTap: () async {
                          await Navigator.of(context).push(
                            AppMotion.fadeRoute<void>(
                              BirdDetailScreen(birdId: b.id!),
                            ),
                          );
                          invalidateBirdCaches(ref, birdId: b.id);
                        },
                        child: ListTile(
                          leading: Hero(
                            tag: 'bird-avatar-${b.id}',
                            child: BirdAvatar(bird: b),
                          ),
                          title: Text(
                            b.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(birdSubtitle(b)),
                          trailing: b.status == 'active'
                              ? Icon(
                                  Icons.chevron_right,
                                  color: scheme.onSurfaceVariant,
                                )
                              : StatusChip(
                                  text: cap(b.status),
                                  color: birdStatusColor(b.status),
                                ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
