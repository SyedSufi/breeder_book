import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';

/// Sort keys understood by [Repo.birds].
const Map<String, String> kBirdSortLabels = {
  'newest': 'Newest first',
  'ring': 'Ring number',
  'age': 'Age (oldest first)',
};

class BirdsFilter {
  final String query;
  final String? status;
  final String sort;

  const BirdsFilter({this.query = '', this.status, this.sort = 'newest'});

  BirdsFilter copyWith({
    String? query,
    String? status,
    bool clearStatus = false,
    String? sort,
  }) {
    return BirdsFilter(
      query: query ?? this.query,
      status: clearStatus ? null : (status ?? this.status),
      sort: sort ?? this.sort,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BirdsFilter &&
      other.query == query &&
      other.status == status &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(query, status, sort);
}

final birdsFilterProvider =
    StateProvider<BirdsFilter>((ref) => const BirdsFilter());

/// Debounced birds list (300ms) keyed off [birdsFilterProvider].
final birdsListProvider = FutureProvider.autoDispose<List<Bird>>((ref) async {
  final filter = ref.watch(birdsFilterProvider);
  await Future<void>.delayed(const Duration(milliseconds: 300));
  return ref.read(repoProvider).birds(
        query: filter.query,
        status: filter.status,
        sort: filter.sort,
      );
});

final birdProvider =
    FutureProvider.autoDispose.family<Bird?, int>((ref, id) async {
  return ref.watch(repoProvider).getBird(id);
});

final birdChildrenProvider =
    FutureProvider.autoDispose.family<List<Bird>, int>((ref, id) async {
  return ref.watch(repoProvider).children(id);
});

final birdPedigreeProvider =
    FutureProvider.autoDispose.family<PedNode, int>((ref, id) async {
  final repo = ref.watch(repoProvider);
  final bird = await repo.getBird(id);
  if (bird == null) {
    return const PedNode();
  }
  return repo.pedigree(bird, depth: 2);
});

void invalidateBirdCaches(WidgetRef ref, {int? birdId}) {
  ref.invalidate(birdsListProvider);
  if (birdId != null) {
    ref.invalidate(birdProvider(birdId));
    ref.invalidate(birdChildrenProvider(birdId));
    ref.invalidate(birdPedigreeProvider(birdId));
  }
}
