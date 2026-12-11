import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/egg_clutch_widgets.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/helpers.dart';
import '../../birds/presentation/bird_detail_screen.dart';
import '../../birds/presentation/bird_form_screen.dart';
import '../../birds/presentation/birds_providers.dart';
import 'chick_saved_screen.dart';
import 'pairs_providers.dart';

/// Everything you can do to a pair's rounds and eggs (start round, add egg,
/// egg actions, hatch + add chick, end / reactivate). Shared by the Pair
/// Detail and Round screens so both behave the same.
class EggFlows {
  final BuildContext context;
  final WidgetRef ref;
  final PairDetailData data;

  EggFlows(this.context, this.ref, this.data);

  Pair get pair => data.pair;
  Repo get _repo => ref.read(repoProvider);

  void refresh() => invalidatePairCaches(ref, pairId: pair.id);

  String get pairCode => 'P-${(pair.id ?? 0).toString().padLeft(3, '0')}';
  String get pairNames =>
      '${data.male?.ringNo ?? 'Removed'} × ${data.female?.ringNo ?? 'Removed'}';

  String roundLabel(int n) => 'R-${n.toString().padLeft(2, '0')}';

  int roundNo(Clutch c) => data.clutches.indexWhere((x) => x.id == c.id) + 1;

  List<Egg> eggsOf(Clutch c) =>
      data.eggs.where((e) => e.clutchId == c.id).toList();

  Clutch? clutchOf(Egg e) {
    for (final c in data.clutches) {
      if (c.id == e.clutchId) return c;
    }
    return null;
  }

  int eggNo(Egg e) {
    final c = clutchOf(e);
    if (c == null) return 1;
    return eggsOf(c).indexWhere((x) => x.id == e.id) + 1;
  }

  /// Expected hatch date (lay date + incubation days) while the egg can still hatch.
  String? dueDate(Egg e) {
    if (e.status != 'laid' && e.status != 'fertile') return null;
    final d = parseIso(e.layDate);
    if (d == null) return null;
    return toIso(d.add(Duration(days: data.incubationDays)));
  }

  void openBird(int id) {
    Navigator.of(context)
        .push(AppMotion.fadeRoute<void>(BirdDetailScreen(birdId: id)))
        .then((_) => refresh());
  }

  // ------------------------------------------------------------- rounds

  Future<void> startRound() async {
    final next = data.clutches.length + 1;
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) {
        final text = Theme.of(ctx).textTheme;
        final muted = text.bodyMedium
            ?.copyWith(color: Theme.of(ctx).colorScheme.onSurfaceVariant);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ready for a new round?', style: text.titleLarge),
            const SizedBox(height: 10),
            Text(
              'This creates ${roundLabel(next)} for $pairNames. Add eggs when they are laid.',
              style: muted,
            ),
            const SizedBox(height: 8),
            Text(
              'No mandatory date, clutch size or other new fields are required.',
              style: muted,
            ),
            const SizedBox(height: 16),
            const AppNotice(
              message:
                  'Starting a round does not alter existing eggs or close earlier rounds.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Start Round'),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    await _repo.addClutch(pair.id!, todayIso());
    refresh();
  }

  Future<bool> deleteRound(Clutch c) async {
    final ok = await confirm(
      context,
      title: 'Delete ${roundLabel(roundNo(c))}?',
      message: 'All eggs in this round will be deleted. Chicks you already '
          'saved as birds are kept.',
      okText: 'Delete Round',
      cancelText: 'Keep Round',
      destructive: true,
    );
    if (!ok) return false;
    await _repo.deleteClutch(c.id!);
    refresh();
    return true;
  }

  // --------------------------------------------------------------- eggs

  Future<void> addEgg(Clutch c) async {
    final lay = await showAppSheet<String>(
      context,
      builder: (_) => _AddEggSheet(
        title: '${roundLabel(roundNo(c))} · New egg',
        incubationDays: data.incubationDays,
      ),
    );
    if (lay == null) return;
    await _repo.saveEgg(Egg(clutchId: c.id!, layDate: lay));
    refresh();
  }

  Future<void> _setStatus(Egg e, String status) async {
    e.status = status;
    e.hatchDate = null;
    e.chickBirdId = null;
    await _repo.saveEgg(e);
    refresh();
  }

  Future<void> _changeLayDate(Egg e) async {
    final d = await pickDateIso(context, initial: e.layDate);
    if (d == null) return;
    e.layDate = d;
    await _repo.saveEgg(e);
    refresh();
  }

  Future<void> _deleteEgg(Egg e) async {
    final ok = await confirm(
      context,
      title: 'Permanently remove this egg?',
      message: e.chickBirdId == null
          ? 'The egg record is deleted from this round. Pair totals will '
              'recalculate. No bird record is affected; this egg has no linked chick.'
          : 'The egg record is deleted from this round. Pair totals will '
              'recalculate. The linked chick stays in your birds.',
      okText: 'Delete Egg',
      cancelText: 'Keep Egg',
      destructive: true,
    );
    if (!ok) return;
    await _repo.deleteEgg(e.id!);
    refresh();
  }

  Future<void> _hatch(Egg e, {required bool createBird}) async {
    int? chickId;
    final clutch = clutchOf(e);
    final label = clutch == null
        ? 'Egg ${eggNo(e)}'
        : '${roundLabel(roundNo(clutch))} · Egg ${eggNo(e)}';
    if (createBird) {
      final prefill = Bird(
        ringNo: '',
        speciesId: data.speciesId,
        gender: 'unknown',
        hatchDate: todayIso(),
        fatherId: pair.maleId,
        motherId: pair.femaleId,
        cage: pair.cage,
        notes: 'Hatched from $label.',
      );
      chickId = await Navigator.of(context).push<int>(
        AppMotion.fadeRoute<int>(BirdFormScreen(
          bird: prefill,
          title: 'Hatch + Add Chick',
          saveLabel: 'Save Chick & Mark Hatched',
          cancelLabel: 'Cancel — keep egg unchanged',
          notice:
              'Prefilled from $pairCode · $label. Egg stays ${eggStatusLabel(e.status)} until this bird saves successfully.',
        )),
      );
      if (chickId == null) return; // cancelled: egg stays unchanged
      invalidateBirdCaches(ref, birdId: chickId);
    }
    e.status = 'hatched';
    e.hatchDate = todayIso();
    e.chickBirdId = chickId;
    await _repo.saveEgg(e);
    refresh();
    if (chickId != null && context.mounted) {
      await Navigator.of(context).push(
        AppMotion.fadeRoute<void>(
          ChickSavedScreen(chickId: chickId, eggLabel: label),
        ),
      );
      refresh();
    }
  }

  Future<void> eggActions(Egg e) async {
    final clutch = clutchOf(e);
    final title = clutch == null
        ? 'Egg ${eggNo(e)}'
        : '${roundLabel(roundNo(clutch))} · Egg ${eggNo(e)}';
    final due = dueDate(e);
    final summary = [
      'Laid ${shortDay(parseIso(e.layDate) ?? DateTime.now())}',
      eggStatusLabel(e.status),
      if (due != null) 'Expected ${shortDay(parseIso(due)!)}',
    ].join(' · ');
    final choice = await showAppSheet<String>(
      context,
      builder: (_) => _EggActionsSheet(
        title: title,
        summary: summary,
        hasChick: e.chickBirdId != null,
      ),
    );
    if (choice == null) return;
    switch (choice) {
      case 'fertile':
        await _setStatus(e, 'fertile');
      case 'infertile':
        await _setStatus(e, 'infertile');
      case 'failed':
        await _setStatus(e, 'failed');
      case 'reset':
        await _setStatus(e, 'laid');
      case 'hatch_chick':
        await _hatch(e, createBird: true);
      case 'hatch_plain':
        await _hatch(e, createBird: false);
      case 'date':
        await _changeLayDate(e);
      case 'open_chick':
        if (e.chickBirdId != null) openBird(e.chickBirdId!);
      case 'delete':
        await _deleteEgg(e);
    }
  }

  // ------------------------------------------------------- end / reactivate

  Future<void> toggleStatus() async {
    final ending = pair.status == 'active';
    final ok = ending
        ? await confirm(
            context,
            title: 'End $pairCode?',
            message:
                'Pair status becomes Ended. Birds, rounds, eggs and linked chicks remain in your records.',
            okText: 'End Pair',
            cancelText: 'Keep Active',
            destructive: true,
          )
        : await confirm(
            context,
            title: 'Reactivate $pairCode?',
            message:
                'Return this pair to Active. Keep the original pairing date, birds and all previous rounds. You can start another round after reactivating. This does not create or reset eggs.',
            okText: 'Reactivate Pair',
          );
    if (!ok) return;
    if (ending) {
      pair.status = 'ended';
      pair.endDate = todayIso();
    } else {
      pair.status = 'active';
      pair.endDate = null;
    }
    await _repo.savePair(pair);
    refresh();
  }
}

class _AddEggSheet extends StatefulWidget {
  final String title;
  final int incubationDays;

  const _AddEggSheet({required this.title, required this.incubationDays});

  @override
  State<_AddEggSheet> createState() => _AddEggSheetState();
}

class _AddEggSheetState extends State<_AddEggSheet> {
  String _lay = todayIso();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final layDate = parseIso(_lay) ?? DateTime.now();
    final expected = layDate.add(Duration(days: widget.incubationDays));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: text.titleLarge),
        const SizedBox(height: 16),
        PickerFormField(
          label: 'Lay date',
          valueText: showDate(_lay),
          onTap: () async {
            final d = await pickDateIso(context, initial: _lay);
            if (d != null && mounted) setState(() => _lay = d);
          },
        ),
        const SizedBox(height: 6),
        const FieldHint('Tap to open the date picker. Defaults to today.'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Expected hatch', style: text.titleMedium),
              const SizedBox(height: 8),
              Text(
                showDate(toIso(expected)),
                style: text.headlineMedium
                    ?.copyWith(color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 8),
              Text(
                '${shortDay(layDate)} + ${widget.incubationDays} incubation days',
                style:
                    text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Status starts as Unknown. Mark fertility after checking.',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(context, _lay),
          child: const Text('Save Egg'),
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

class _EggActionsSheet extends StatelessWidget {
  final String title;
  final String summary;
  final bool hasChick;

  const _EggActionsSheet({
    required this.title,
    required this.summary,
    required this.hasChick,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget row(String label, String value,
        {IconData trailing = LucideIcons.chevronRight,
        String? sub,
        bool danger = false,
        bool locked = false}) {
      final ink = danger ? scheme.error : null;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: !locked,
        title: Text(label, style: text.titleSmall?.copyWith(color: ink)),
        subtitle: sub == null ? null : Text(sub),
        trailing:
            Icon(trailing, size: 20, color: ink ?? scheme.onSurfaceVariant),
        onTap: locked ? null : () => Navigator.pop(context, value),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(summary,
                  style: text.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppSurfaceCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Update egg', style: text.titleMedium),
              row('Mark Fertile', 'fertile'),
              row('Mark Infertile', 'infertile'),
              row('Mark Failed', 'failed'),
              row('Hatched + Add Chick', 'hatch_chick',
                  trailing: LucideIcons.egg),
              row('Hatched Without Bird Record', 'hatch_plain',
                  trailing: LucideIcons.egg),
              row('Reset Status', 'reset'),
              row('Change Lay Date', 'date'),
              row(
                'Open Linked Chick',
                'open_chick',
                sub: hasChick
                    ? null
                    : 'Available only after a linked chick saves',
                trailing:
                    hasChick ? LucideIcons.chevronRight : LucideIcons.lock,
                locked: !hasChick,
              ),
              row('Delete Egg', 'delete',
                  trailing: LucideIcons.trash2, danger: true),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
