import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/helpers.dart';
import 'pair_detail_screen.dart';
import 'pair_form_screen.dart';
import 'pairs_providers.dart';

class PairsScreen extends ConsumerWidget {
  const PairsScreen({super.key});

  Future<void> _newPair(BuildContext context, WidgetRef ref) async {
    final id = await Navigator.of(context).push<int>(
      AppMotion.fadeRoute<int>(const PairFormScreen()),
    );
    if (!context.mounted) return;
    if (id != null) {
      await Navigator.of(context).push(
        AppMotion.fadeRoute<void>(PairDetailScreen(pairId: id)),
      );
    }
    invalidatePairCaches(ref, pairId: id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPairs = ref.watch(pairsListProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final pairs = asyncPairs.valueOrNull;
    final loading = pairs == null && asyncPairs.isLoading;
    final failed = asyncPairs.hasError && pairs == null;

    final children = <Widget>[];
    if (failed) {
      children.add(
        ErrorState(onRetry: () => ref.invalidate(pairsListProvider)),
      );
    } else if (loading) {
      children.addAll([
        Text(
          'Loading local records...',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const AppSkeletonList(),
      ]);
    } else if (pairs == null || pairs.isEmpty) {
      children.addAll(const [
        Align(
          alignment: Alignment.centerLeft,
          child: AppTagChip(label: '0 pairs'),
        ),
        EmptyState(
          icon: LucideIcons.heart,
          title: 'Start your breeding record',
          message:
              'Choose two birds of the same species to create your first pair.',
        ),
        AppNotice(
          message:
              'Add birds before creating a pair. Your individual bird records stay separate from pair history.',
        ),
      ]);
    } else {
      children.add(Align(
        alignment: Alignment.centerLeft,
        child: AppTagChip(
          label: pairs.length == 1 ? '1 pair' : '${pairs.length} pairs',
        ),
      ));
      for (final p in pairs) {
        children.add(_PairRow(
          pair: p,
          onTap: () async {
            await Navigator.of(context).push(
              AppMotion.fadeRoute<void>(PairDetailScreen(pairId: p.id!)),
            );
            invalidatePairCaches(ref, pairId: p.id);
          },
        ));
      }
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppPageHeader(title: 'Pairs', trailing: AppBrandMark()),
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
                  onPressed: () => _newPair(context, ref),
                  child: const Text('+ New Pair'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PairRow extends StatelessWidget {
  final Pair pair;
  final VoidCallback onTap;

  const _PairRow({required this.pair, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final details = [
      if ((pair.cage ?? '').isNotEmpty) 'Cage ${pair.cage}',
      if (pair.startDate != null) 'Since ${showDate(pair.startDate)}',
    ].join(' · ');

    return AppSurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(LucideIcons.heart, size: 32, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pair.maleRing ?? '?'} × ${pair.femaleRing ?? '?'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
                ),
                const SizedBox(height: 3),
                Text('Male × Female', style: muted),
                if (details.isNotEmpty) Text(details, style: muted),
                const SizedBox(height: 3),
                StatusChip(text: cap(pair.status)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
