import 'package:flutter/material.dart';

import '../constants.dart';
import '../db/repository.dart';
import '../utils.dart';
import '../models/models.dart';
import 'app_chrome.dart';
import 'bird_row.dart';
import 'section_chrome.dart';
import 'helpers.dart';

/// Page to pick an existing bird (Figma "Choose male bird"). [genders] limits
/// the list (e.g. ['male', 'unknown'] when choosing a father).
Future<Bird?> pickBird(
  BuildContext context, {
  required Repo repo,
  required String title,
  List<String>? genders,
  int? excludeId,
}) {
  return Navigator.of(context).push<Bird>(MaterialPageRoute(
    builder: (_) => _BirdPickerScreen(
      repo: repo,
      title: title,
      genders: genders,
      excludeId: excludeId,
    ),
  ));
}

class _BirdPickerScreen extends StatefulWidget {
  final Repo repo;
  final String title;
  final List<String>? genders;
  final int? excludeId;

  const _BirdPickerScreen({
    required this.repo,
    required this.title,
    this.genders,
    this.excludeId,
  });

  @override
  State<_BirdPickerScreen> createState() => _BirdPickerScreenState();
}

class _BirdPickerScreenState extends State<_BirdPickerScreen> {
  String _query = '';
  int? _speciesId;
  String? _status;
  List<Species> _species = const [];
  Bird? _selected;
  late Future<List<Bird>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
    widget.repo.species().then((l) {
      if (mounted) setState(() => _species = l);
    });
  }

  void _refetch() => setState(() => _future = _fetch());

  Future<void> _pickSpecies() async {
    final r = await showOptionSheet<int?>(
      context,
      title: 'Species',
      selected: _speciesId,
      options: [
        const SheetOption<int?>(value: null, label: 'All species'),
        for (final s in _species) SheetOption<int?>(value: s.id, label: s.name),
      ],
    );
    if (!mounted || r == _speciesId) return;
    _speciesId = r;
    _refetch();
  }

  Future<void> _pickStatus() async {
    final r = await showOptionSheet<String?>(
      context,
      title: 'Status',
      selected: _status,
      options: [
        const SheetOption<String?>(value: null, label: 'All statuses'),
        for (final st in kBirdStatuses)
          SheetOption<String?>(value: st, label: cap(st)),
      ],
    );
    if (!mounted || r == _status) return;
    _status = r;
    _refetch();
  }

  Future<List<Bird>> _fetch() => widget.repo.birds(
        query: _query,
        genders: widget.genders,
        excludeId: widget.excludeId,
        speciesId: _speciesId,
        status: _status,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: widget.title,
              onBack: () => Navigator.pop(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: AppSearchField(
                hintText: 'Search registered birds',
                onChanged: (v) {
                  _query = v;
                  _refetch();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (widget.genders != null && widget.genders!.isNotEmpty)
                    _FilterChip(
                      label: '✓ ${cap(widget.genders!.first)}',
                    ),
                  _FilterChip(
                    label: _speciesId == null
                        ? 'All species'
                        : _species
                            .firstWhere((x) => x.id == _speciesId,
                                orElse: () => const Species(name: 'Species'))
                            .name,
                    onTap: _pickSpecies,
                  ),
                  _FilterChip(
                    label: _status == null ? 'All statuses' : cap(_status!),
                    onTap: _pickStatus,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Bird>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ErrorState(
                        onRetry: () => setState(() => _future = _fetch()));
                  }
                  if (!snap.hasData) return const AppLoadingBody();
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off,
                      title: 'No matching birds',
                      message: 'Try another ring number or species.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final b = list[i];
                      final selected = _selected?.id == b.id;
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: BirdRow(
                          bird: b,
                          onTap: () => setState(() => _selected = b),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: _selected == null
                      ? null
                      : () => Navigator.pop(context, _selected),
                  child: const Text('Use selected bird'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _FilterChip({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimaryContainer)),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down,
                    size: 18, color: scheme.onPrimaryContainer),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
