import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/helpers.dart';
import 'birds_providers.dart';

// "Filter Birds" and "Sort Birds" from the design, as bottom sheets.

/// Returns the new filter (status / species / gender changed) or null if the
/// sheet was cancelled. The text query is kept as it is.
Future<BirdsFilter?> showBirdFilterSheet(
  BuildContext context, {
  required BirdsFilter current,
  required List<Species> species,
  required Repo repo,
}) {
  return showAppSheet<BirdsFilter>(
    context,
    builder: (_) =>
        _FilterSheet(current: current, species: species, repo: repo),
  );
}

class _FilterSheet extends StatefulWidget {
  final BirdsFilter current;
  final List<Species> species;
  final Repo repo;

  const _FilterSheet({
    required this.current,
    required this.species,
    required this.repo,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late BirdsFilter _draft = widget.current;

  Future<int> _count() async => (await widget.repo.birds(
        query: _draft.query,
        status: _draft.status,
        speciesId: _draft.speciesId,
        genders: _draft.gender == null ? null : [_draft.gender!],
      ))
          .length;

  String? _speciesName() {
    for (final s in widget.species) {
      if (s.id == _draft.speciesId) return s.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final chips = <String>[
      if (_speciesName() != null) _speciesName()!,
      if (_draft.status != null) cap(_draft.status!),
      if (_draft.gender != null) cap(_draft.gender!),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Filter Birds', style: text.titleLarge),
        const SizedBox(height: 16),
        AppSelectField<String>(
          label: 'Status',
          value: _draft.status ?? '',
          options: [
            const SheetOption(value: '', label: 'Any status'),
            for (final s in kBirdStatuses) SheetOption(value: s, label: cap(s)),
          ],
          onChanged: (v) => setState(() => _draft = v.isEmpty
              ? _draft.copyWith(clearStatus: true)
              : _draft.copyWith(status: v)),
        ),
        const SizedBox(height: 12),
        AppSelectField<String>(
          label: 'Species',
          value: _draft.speciesId?.toString() ?? '',
          options: [
            const SheetOption(value: '', label: 'Any species'),
            for (final s in widget.species)
              SheetOption(value: '${s.id}', label: s.name),
          ],
          onChanged: (v) => setState(() => _draft = v.isEmpty
              ? _draft.copyWith(clearSpecies: true)
              : _draft.copyWith(speciesId: int.parse(v))),
        ),
        const SizedBox(height: 12),
        AppSelectField<String>(
          label: 'Gender',
          value: _draft.gender ?? '',
          options: [
            const SheetOption(value: '', label: 'Any gender'),
            for (final g in kBirdGenderFilters)
              SheetOption(value: g, label: cap(g)),
          ],
          onChanged: (v) => setState(() => _draft = v.isEmpty
              ? _draft.copyWith(clearGender: true)
              : _draft.copyWith(gender: v)),
        ),
        const SizedBox(height: 16),
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current selection', style: text.titleMedium),
              const SizedBox(height: 10),
              if (chips.isEmpty)
                Text(
                  'No filters. All birds are shown.',
                  style:
                      text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final c in chips) AppTagChip(label: c)],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<int>(
          future: _count(),
          builder: (context, snap) {
            final n = snap.data;
            final label = n == null
                ? 'Show birds'
                : n == 1
                    ? 'Show 1 matching bird'
                    : 'Show $n matching birds';
            return FilledButton(
              onPressed: () => Navigator.pop(context, _draft),
              child: Text(label),
            );
          },
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => setState(() => _draft = _draft.copyWith(
                clearStatus: true,
                clearSpecies: true,
                clearGender: true,
              )),
          child: const Text('Clear all'),
        ),
      ],
    );
  }
}

/// Returns (sort key, descending) or null if cancelled.
Future<({String sort, bool descending})?> showBirdSortSheet(
  BuildContext context, {
  required String sort,
  required bool descending,
}) {
  return showAppSheet<({String sort, bool descending})>(
    context,
    builder: (_) => _SortSheet(sort: sort, descending: descending),
  );
}

/// Direction wording per sort key.
({String asc, String desc}) _directionLabels(String sort) {
  switch (sort) {
    case 'ring_year':
      return (
        asc: 'Ascending · oldest ring year first',
        desc: 'Descending · newest ring year first'
      );
    case 'age':
      return (
        asc: 'Ascending · oldest bird first',
        desc: 'Descending · youngest bird first'
      );
    case 'recent':
      return (asc: 'Ascending · added first', desc: 'Descending · added last');
    default:
      return (asc: 'Ascending · A → Z', desc: 'Descending · Z → A');
  }
}

class _SortSheet extends StatefulWidget {
  final String sort;
  final bool descending;

  const _SortSheet({required this.sort, required this.descending});

  @override
  State<_SortSheet> createState() => _SortSheetState();
}

class _SortSheetState extends State<_SortSheet> {
  late String _sort = widget.sort;
  late bool _desc = widget.descending;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final dir = _directionLabels(_sort);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Sort Birds', style: text.titleLarge),
        const SizedBox(height: 16),
        AppSurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text('Sort by', style: text.titleMedium),
              ),
              for (final e in kBirdSortLabels.entries)
                ListTile(
                  title: Text(e.value),
                  trailing: Icon(
                    e.key == _sort
                        ? LucideIcons.circleCheck
                        : LucideIcons.circle,
                    color: e.key == _sort
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  onTap: () => setState(() {
                    _sort = e.key;
                    _desc = defaultDescendingFor(e.key);
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppSelectField<bool>(
          label: 'Direction',
          value: _desc,
          options: [
            SheetOption(value: false, label: dir.asc),
            SheetOption(value: true, label: dir.desc),
          ],
          onChanged: (v) => setState(() => _desc = v),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, (sort: _sort, descending: _desc)),
          child: const Text('Apply Sort'),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
