import 'package:flutter/material.dart';

import '../db/repository.dart';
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
  Bird? _selected;
  late Future<List<Bird>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<Bird>> _fetch() => widget.repo.birds(
        query: _query,
        genders: widget.genders,
        excludeId: widget.excludeId,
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
                onChanged: (v) => setState(() {
                  _query = v;
                  _future = _fetch();
                }),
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
