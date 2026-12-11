import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';

/// Sort keys understood by [Repo.birds] (labels follow the Figma sort screen).
const Map<String, String> kBirdSortLabels = {
  'ring': 'Ring number',
  'ring_year': 'Ring year',
  'age': 'Hatch date / age',
  'species': 'Species',
  'recent': 'Recently added',
};

const List<String> kBirdGenderFilters = ['male', 'female', 'unknown'];

/// A sort key plus its natural default direction (recent first, others A-Z).
bool defaultDescendingFor(String sort) => sort == 'recent';

class BirdsFilter {
  final String query;
  final String? status;
  final int? speciesId;
  final String? gender;
  final String sort;
  final bool descending;

  const BirdsFilter({
    this.query = '',
    this.status,
    this.speciesId,
    this.gender,
    this.sort = 'recent',
    this.descending = true,
  });

  /// Anything that narrows the list (sort does not count).
  bool get hasFilters =>
      query.trim().isNotEmpty ||
      status != null ||
      speciesId != null ||
      gender != null;

  BirdsFilter copyWith({
    String? query,
    String? status,
    int? speciesId,
    String? gender,
    bool clearStatus = false,
    bool clearSpecies = false,
    bool clearGender = false,
    String? sort,
    bool? descending,
  }) {
    return BirdsFilter(
      query: query ?? this.query,
      status: clearStatus ? null : (status ?? this.status),
      speciesId: clearSpecies ? null : (speciesId ?? this.speciesId),
      gender: clearGender ? null : (gender ?? this.gender),
      sort: sort ?? this.sort,
      descending: descending ?? this.descending,
    );
  }

  /// Same sort, no filters.
  BirdsFilter cleared() => BirdsFilter(sort: sort, descending: descending);

  @override
  bool operator ==(Object other) =>
      other is BirdsFilter &&
      other.query == query &&
      other.status == status &&
      other.speciesId == speciesId &&
      other.gender == gender &&
      other.sort == sort &&
      other.descending == descending;

  @override
  int get hashCode =>
      Object.hash(query, status, speciesId, gender, sort, descending);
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
        speciesId: filter.speciesId,
        genders: filter.gender == null ? null : [filter.gender!],
        sort: filter.sort,
        descending: filter.descending,
      );
});

/// All birds in the app, ignoring filters ("1 result · 11 total birds").
final birdsTotalProvider = FutureProvider.autoDispose<int>((ref) async {
  final counts = await ref.watch(repoProvider).counts();
  return counts['birds'] ?? 0;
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
  ref.invalidate(birdsTotalProvider);
  if (birdId != null) {
    ref.invalidate(birdProvider(birdId));
    ref.invalidate(birdChildrenProvider(birdId));
    ref.invalidate(birdPedigreeProvider(birdId));
  }
}
