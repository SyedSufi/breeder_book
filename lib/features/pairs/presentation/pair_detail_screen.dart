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
import '../../birds/presentation/bird_detail_screen.dart';
import '../../birds/presentation/bird_form_screen.dart';
import '../../birds/presentation/birds_providers.dart';
import 'pair_form_screen.dart';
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

  Future<void> _refresh(WidgetRef ref) async {
    invalidatePairCaches(ref, pairId: pairId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = data.pair;
    final eggs = data.eggs;
    final clutches = data.clutches;
    final male = data.male;
    final female = data.female;
    final incubationDays = data.incubationDays;
    final speciesId = data.speciesId;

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
      await _refresh(ref);
    }

    Future<void> deletePair() async {
      final ok = await confirm(
        context,
        title: 'Delete pair?',
        message:
            'This deletes the pair with all its rounds and eggs. The chicks you already saved as birds are kept.',
        okText: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await ref.read(repoProvider).deletePair(pairId);
      invalidatePairCaches(ref, pairId: pairId);
      if (context.mounted) Navigator.pop(context);
    }

    Future<void> toggleStatus() async {
      if (p.status == 'active') {
        p.status = 'ended';
        p.endDate = todayIso();
      } else {
        p.status = 'active';
        p.endDate = null;
      }
      await ref.read(repoProvider).savePair(p);
      await _refresh(ref);
    }

    Future<void> addClutch() async {
      await ref.read(repoProvider).addClutch(pairId, todayIso());
      await _refresh(ref);
    }

    Future<void> deleteClutch(Clutch c) async {
      final ok = await confirm(
        context,
        title: 'Delete this round?',
        message: 'All eggs in this round will be deleted.',
        okText: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await ref.read(repoProvider).deleteClutch(c.id!);
      await _refresh(ref);
    }

    Future<void> addEgg(Clutch c) async {
      final d = await pickDateIso(context, initial: todayIso());
      if (d == null) return;
      await ref.read(repoProvider).saveEgg(Egg(clutchId: c.id!, layDate: d));
      await _refresh(ref);
    }

    String? dueDate(Egg e) {
      if (e.status != 'laid' && e.status != 'fertile') return null;
      final d = parseIso(e.layDate);
      if (d == null) return null;
      return toIso(d.add(Duration(days: incubationDays)));
    }

    Future<void> setStatus(Egg e, String status) async {
      e.status = status;
      e.hatchDate = null;
      e.chickBirdId = null;
      await ref.read(repoProvider).saveEgg(e);
      await _refresh(ref);
    }

    Future<void> hatch(Egg e, {required bool createBird}) async {
      int? chickId;
      if (createBird) {
        final prefill = Bird(
          ringNo: '',
          speciesId: speciesId,
          gender: 'unknown',
          hatchDate: todayIso(),
          fatherId: p.maleId,
          motherId: p.femaleId,
          cage: p.cage,
        );
        chickId = await Navigator.of(context).push<int>(
          AppMotion.fadeRoute<int>(BirdFormScreen(bird: prefill)),
        );
        if (chickId == null) return;
        invalidateBirdCaches(ref, birdId: chickId);
      }
      e.status = 'hatched';
      e.hatchDate = todayIso();
      e.chickBirdId = chickId;
      await ref.read(repoProvider).saveEgg(e);
      await _refresh(ref);
    }

    Future<void> changeLayDate(Egg e) async {
      final d = await pickDateIso(context, initial: e.layDate);
      if (d == null) return;
      e.layDate = d;
      await ref.read(repoProvider).saveEgg(e);
      await _refresh(ref);
    }

    Future<void> deleteEgg(Egg e) async {
      final ok = await confirm(
        context,
        title: 'Delete egg?',
        message: 'The egg record will be removed.',
        okText: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await ref.read(repoProvider).deleteEgg(e.id!);
      await _refresh(ref);
    }

    void openBird(int id) {
      Navigator.of(context)
          .push(
        AppMotion.fadeRoute<void>(BirdDetailScreen(birdId: id)),
      )
          .then((_) {
        _refresh(ref);
      });
    }

    Future<void> eggActions(Egg e, int number) async {
      await showEggActionsSheet(
        context,
        eggNumber: number,
        actions: [
          EggAction(
            icon: Icons.child_care,
            title: 'Hatched - add chick as a bird',
            subtitle: 'Parents are filled in automatically',
            onTap: () => hatch(e, createBird: true),
          ),
          EggAction(
            icon: Icons.child_care_outlined,
            title: 'Hatched - without bird record',
            onTap: () => hatch(e, createBird: false),
          ),
          EggAction(
            icon: Icons.check_circle_outline,
            title: 'Fertile',
            onTap: () => setStatus(e, 'fertile'),
          ),
          EggAction(
            icon: Icons.block,
            title: 'Infertile',
            onTap: () => setStatus(e, 'infertile'),
          ),
          EggAction(
            icon: Icons.close,
            title: 'Failed / dead in shell',
            onTap: () => setStatus(e, 'failed'),
          ),
          EggAction(
            icon: Icons.restart_alt,
            title: 'Reset to "laid"',
            onTap: () => setStatus(e, 'laid'),
          ),
          EggAction(
            icon: Icons.event,
            title: 'Change lay date',
            onTap: () => changeLayDate(e),
          ),
          if (e.chickBirdId != null)
            EggAction(
              icon: Icons.open_in_new,
              title: 'Open chick',
              onTap: () => openBird(e.chickBirdId!),
            ),
          EggAction(
            icon: Icons.delete_outline,
            title: 'Delete egg',
            destructive: true,
            onTap: () => deleteEgg(e),
          ),
        ],
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    // Next egg that is due (soonest), for the warm "Hatching soon" notice.
    Egg? soonEgg;
    var soonRound = 0;
    var soonNo = 0;
    String? soonDue;
    for (var i = 0; i < clutches.length; i++) {
      final inRound = eggs.where((e) => e.clutchId == clutches[i].id).toList();
      for (var j = 0; j < inRound.length; j++) {
        final due = dueDate(inRound[j]);
        if (due == null || !isDueSoon(due)) continue;
        if (soonDue == null || due.compareTo(soonDue) < 0) {
          soonEgg = inRound[j];
          soonDue = due;
          soonRound = i + 1;
          soonNo = j + 1;
        }
      }
    }

    String roundLabel(int n) => 'R-${n.toString().padLeft(2, '0')}';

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
              onTap: () => openBird(b.id!),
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
                        '${male?.ringNo ?? 'Removed'} × ${female?.ringNo ?? 'Removed'}',
                        style: text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          speciesNameOf(male, female),
                          'P-${(p.id ?? 0).toString().padLeft(3, '0')}',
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
        '${data.speciesName ?? 'Incubation'}: $incubationDays days',
        style: muted,
      ),
      if (soonEgg != null && soonDue != null)
        AppNotice(
          warning: true,
          message:
              'Hatching soon · ${roundLabel(soonRound)} Egg $soonNo · Expected ${shortDay(parseIso(soonDue)!)}, ${_inDays(daysUntil(soonDue)!)}.',
        ),
      Text('Rounds', style: text.titleLarge),
      if (clutches.isEmpty)
        Text(
          'No rounds yet. Tap "+ New Round" when the hen starts laying, then add each egg.',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      for (var i = clutches.length - 1; i >= 0; i--)
        ClutchRoundCard(
          roundLabel: roundLabel(i + 1),
          clutch: clutches[i],
          eggs: eggs.where((e) => e.clutchId == clutches[i].id).toList(),
          dueDateFor: dueDate,
          onAddEgg: () => addEgg(clutches[i]),
          onDeleteRound: () => deleteClutch(clutches[i]),
          onEggTap: eggActions,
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
            onPressed: toggleStatus,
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
                  onPressed: addClutch,
                  child: const Text('+ New Round'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String? speciesNameOf(Bird? a, Bird? b) =>
      a?.speciesName ?? b?.speciesName;

  static String _inDays(int d) {
    if (d < 0) return '${-d} ${-d == 1 ? 'day' : 'days'} overdue';
    if (d == 0) return 'today';
    return 'in $d ${d == 1 ? 'day' : 'days'}';
  }
}
