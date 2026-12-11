import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/egg_clutch_widgets.dart';
import '../../../core/widgets/section_chrome.dart';
import '../../birds/presentation/birds_providers.dart';
import 'egg_flows.dart';
import 'pairs_providers.dart';

/// One round of a pair: its eggs, tap an egg for the actions sheet.
class RoundScreen extends ConsumerWidget {
  final int pairId;
  final int clutchId;

  const RoundScreen({super.key, required this.pairId, required this.clutchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetail = ref.watch(pairDetailProvider(pairId));
    final data = asyncDetail.valueOrNull;
    Clutch? clutch;
    if (data != null) {
      for (final c in data.clutches) {
        if (c.id == clutchId) clutch = c;
      }
    }

    if (data == null || clutch == null) {
      if (data != null && clutch == null) {
        // The round was deleted: leave this screen.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) Navigator.maybePop(context);
        });
      }
      return Scaffold(
        body: SafeArea(
          child: Column(children: [
            AppPageHeader(
              title: 'Round',
              onBack: () => Navigator.maybePop(context),
            ),
            const Expanded(child: AppLoadingBody()),
          ]),
        ),
      );
    }

    final flows = EggFlows(context, ref, data);
    final eggs = flows.eggsOf(clutch);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final label = flows.roundLabel(flows.roundNo(clutch));

    final items = <Widget>[
      Text('${flows.pairCode} · ${flows.pairNames}', style: text.bodyMedium),
      Align(
        alignment: Alignment.centerLeft,
        child: AppTagChip(
          label:
              'Started ${showDate(clutch.startDate)} · ${eggs.length == 1 ? '1 egg' : '${eggs.length} eggs'}',
        ),
      ),
      if (eggs.isEmpty)
        Text('No eggs yet. Tap "+ Add Egg" when the hen lays one.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
      for (var i = 0; i < eggs.length; i++)
        EggCard(
          number: i + 1,
          egg: eggs[i],
          dueIso: flows.dueDate(eggs[i]),
          chickLabel: eggs[i].chickBirdId == null
              ? null
              : ref
                  .watch(birdProvider(eggs[i].chickBirdId!))
                  .valueOrNull
                  ?.ringYearLabel,
          onTap: () => flows.eggActions(eggs[i]),
          onOpenChick: eggs[i].chickBirdId == null
              ? null
              : () => flows.openBird(eggs[i].chickBirdId!),
        ),
      AppNotice(
        message:
            'Expected hatch = lay date + ${data.incubationDays} days. “Hatching soon” means within 3 days.',
      ),
      TextButton(
        onPressed: () async {
          if (await flows.deleteRound(clutch!) && context.mounted) {
            Navigator.maybePop(context);
          }
        },
        child: const Text('Delete Round'),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Round $label',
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
                  onPressed: () => flows.addEgg(clutch!),
                  child: const Text('+ Add Egg'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
