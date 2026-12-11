import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/egg_clutch_widgets.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/section_chrome.dart';
import 'egg_flows.dart';
import 'pair_form_screen.dart';
import 'round_screen.dart';
import 'pairs_providers.dart';

class PairDetailScreen extends ConsumerWidget {
  final int pairId;

  const PairDetailScreen({super.key, required this.pairId});

  Widget _shell(BuildContext context, Widget body) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppPageHeader(
                title: 'Pair Detail',
                onBack: () => Navigator.maybePop(context),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(pairDetailProvider(pairId));

    return asyncDetail.when(
      loading: () => _shell(context, const AppLoadingBody()),
      error: (e, _) => _shell(
        context,
        ErrorState(onRetry: () => invalidatePairCaches(ref, pairId: pairId)),
      ),
      data: (data) {
        if (data == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.pop(context);
          });
          return _shell(context, const AppLoadingBody());
        }
        return _PairDetailBody(pairId: pairId, data: data);
      },
    );
  }
}

class _PairDetailBody extends ConsumerWidget {
  final int pairId;
  final PairDetailData data;

  const _PairDetailBody({required this.pairId, required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = data.pair;
    final eggs = data.eggs;
    final clutches = data.clutches;
    final male = data.male;
    final female = data.female;
    final flows = EggFlows(context, ref, data);

    final hatched = eggs.where((e) => e.status == 'hatched').length;
    final fertileOnly = eggs.where((e) => e.status == 'fertile').length;
    final infertile = eggs.where((e) => e.status == 'infertile').length;
    final failed = eggs.where((e) => e.status == 'failed').length;
    // Design's proposed definitions: fertile includes hatched; failed eggs
    // (fertility unknown) are left out of both rates.
    final fertile = fertileOnly + hatched;
    final fertility = hatchRatePercent(fertile, fertile + infertile);
    final hatchRate = hatchRatePercent(hatched, fertile);

    Future<void> editPair() async {
      await Navigator.of(context).push(
        AppMotion.fadeRoute<int>(PairFormScreen(pair: p)),
      );
      flows.refresh();
    }

    Future<void> deletePair() async {
      final ok = await confirm(
        context,
        title: 'Delete pair?',
        message:
            'This deletes the pair with all its rounds and eggs. The chicks you already saved as birds are kept.',
        okText: 'Delete Pair',
        cancelText: 'Keep Pair',
        destructive: true,
      );
      if (!ok) return;
      await ref.read(repoProvider).deletePair(pairId);
      invalidatePairCaches(ref, pairId: pairId);
      if (context.mounted) Navigator.pop(context);
    }

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    // Soonest egg that is due, for the amber "Hatching soon" notice.
    var soonRound = 0;
    var soonNo = 0;
    String? soonDue;
    for (var i = 0; i < clutches.length; i++) {
      final inRound = flows.eggsOf(clutches[i]);
      for (var j = 0; j < inRound.length; j++) {
        final due = flows.dueDate(inRound[j]);
        if (due == null || !isDueSoon(due)) continue;
        if (soonDue == null || due.compareTo(soonDue) < 0) {
          soonDue = due;
          soonRound = i + 1;
          soonNo = j + 1;
        }
      }
    }

    Widget pairHeader() {
      Widget photo(Bird? b) => b == null
          ? Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(LucideIcons.bird, color: scheme.primary),
            )
          : InkWell(
              onTap: () => flows.openBird(b.id!),
              child: BirdPhoto(bird: b, size: 56),
            );
      return AppSurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                photo(male),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        flows.pairNames,
                        style: text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          male?.speciesName ?? female?.speciesName,
                          flows.pairCode,
                        ].whereType<String>().join(' · '),
                        style: muted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                photo(female),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      if ((p.cage ?? '').isNotEmpty) p.cage!,
                      if (p.startDate != null) showDate(p.startDate),
                      if (p.endDate != null) 'ended ${showDate(p.endDate)}',
                    ].join(' · '),
                    style: muted,
                  ),
                ),
                StatusChip(text: cap(p.status)),
              ],
            ),
          ],
        ),
      );
    }

    Widget stat(String value, String label) => Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: text.titleLarge
                      ?.copyWith(color: scheme.onPrimaryContainer)),
              const SizedBox(height: 4),
              Text(label, style: muted),
            ],
          ),
        );
    String pct(int? v) => v == null ? '—' : '$v%';

    String inDays(int d) {
      if (d < 0) return '${-d} ${-d == 1 ? 'day' : 'days'} overdue';
      if (d == 0) return 'today';
      return 'in $d ${d == 1 ? 'day' : 'days'}';
    }

    final items = <Widget>[
      pairHeader(),
      Column(
        children: [
          Row(
            children: [
              Expanded(child: stat('${eggs.length}', 'total eggs')),
              const SizedBox(width: 12),
              Expanded(child: stat('$fertile', 'fertile¹')),
              const SizedBox(width: 12),
              Expanded(child: stat('$infertile', 'infertile')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: stat('$hatched', 'hatched')),
              const SizedBox(width: 12),
              Expanded(child: stat(pct(fertility), 'fertility¹')),
              const SizedBox(width: 12),
              Expanded(child: stat(pct(hatchRate), 'hatch rate²')),
            ],
          ),
        ],
      ),
      Text(
        '${failed == 1 ? '1 failed egg' : '$failed failed eggs'} · '
        '${data.speciesName ?? 'Incubation'}: ${data.incubationDays} days',
        style: muted,
      ),
      if (soonDue != null)
        AppNotice(
          warning: true,
          message:
              'Hatching soon · ${flows.roundLabel(soonRound)} Egg $soonNo · Expected ${shortDay(parseIso(soonDue)!)}, ${inDays(daysUntil(soonDue)!)}.',
        ),
      Text('Rounds', style: text.titleLarge),
      if (clutches.isEmpty)
        Text(
          'No rounds yet. Tap "+ New Round" when the hen starts laying, then add each egg.',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      for (var i = clutches.length - 1; i >= 0; i--)
        ClutchRoundCard(
          roundLabel: flows.roundLabel(i + 1),
          clutch: clutches[i],
          eggs: flows.eggsOf(clutches[i]),
          onOpen: () async {
            await Navigator.of(context).push(
              AppMotion.fadeRoute<void>(
                RoundScreen(pairId: pairId, clutchId: clutches[i].id!),
              ),
            );
            flows.refresh();
          },
          onAddEgg: () => flows.addEgg(clutches[i]),
        ),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
        ),
        onPressed: editPair,
        child: const Text('Edit Pair'),
      ),
      Column(
        children: [
          TextButton(
            onPressed: flows.toggleStatus,
            child: Text(p.status == 'active' ? 'End Pair' : 'Reactivate Pair'),
          ),
          TextButton(onPressed: deletePair, child: const Text('Delete Pair')),
        ],
      ),
      Text(
        '¹ Fertile includes hatched eggs; fertility = fertile ÷ (fertile + infertile). '
        '² Hatch rate = hatched ÷ fertile. Failed eggs are left out of both.',
        style: muted,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Pair Detail',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (_, i) => items[i],
              ),
            ),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: flows.startRound,
                  child: const Text('+ New Round'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
