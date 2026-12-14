import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../theme/lucide_icons.dart';
import '../utils.dart';

/// Egg status as written in the design ("laid" is shown as Unknown until the
/// breeder checks fertility).
String eggStatusLabel(String status) {
  switch (status) {
    case 'fertile':
      return 'Fertile';
    case 'infertile':
      return 'Infertile';
    case 'failed':
      return 'Failed';
    case 'hatched':
      return 'Hatched';
    default:
      return 'Unknown';
  }
}

/// Small pill for an egg's status; fertile / hatched get a check mark.
class EggStatusChip extends StatelessWidget {
  final String status;

  const EggStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final good = status == 'fertile' || status == 'hatched';
    final bad = status == 'failed';
    final bg = bad ? scheme.errorContainer : scheme.primaryContainer;
    final ink = bad ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (good) ...[
            Icon(LucideIcons.check, size: 14, color: ink),
            const SizedBox(width: 4),
          ],
          Text(
            eggStatusLabel(status),
            style:
                Theme.of(context).textTheme.labelMedium?.copyWith(color: ink),
          ),
        ],
      ),
    );
  }
}

/// "Hatching soon" amber pill.
class HatchingSoonChip extends StatelessWidget {
  const HatchingSoonChip({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        'Hatching soon',
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: scheme.onTertiaryContainer),
      ),
    );
  }
}

/// One egg on the Round screen.
class EggCard extends StatelessWidget {
  final int number;
  final Egg egg;
  final String? dueIso;
  final String? chickLabel;
  final VoidCallback onTap;
  final VoidCallback? onOpenChick;

  const EggCard({
    super.key,
    required this.number,
    required this.egg,
    required this.onTap,
    this.dueIso,
    this.chickLabel,
    this.onOpenChick,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final soon = isDueSoon(dueIso);
    final days = daysUntil(dueIso);

    final main = egg.status == 'hatched'
        ? 'Laid ${showDate(egg.layDate)} · Hatched ${showDate(egg.hatchDate)}'
        : dueIso != null
            ? 'Laid ${showDate(egg.layDate)} · Expected ${shortDay(parseIso(dueIso)!)}'
            : 'Laid ${showDate(egg.layDate)}';
    final hint = [
      if (dueIso != null && days != null)
        days < 0
            ? '${-days} days past expected hatch'
            : days == 0
                ? 'Expected to hatch today'
                : '$days ${days == 1 ? 'day' : 'days'} to expected hatch',
      if (egg.chickBirdId == null && egg.status != 'hatched') 'No chick linked',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Egg $number',
                    style: text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                EggStatusChip(status: egg.status),
                const Spacer(),
                if (soon && dueIso != null) const HatchingSoonChip(),
              ],
            ),
            const SizedBox(height: 8),
            Text(main, style: text.bodyMedium),
            if (hint.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(hint, style: muted),
            ],
            if (egg.chickBirdId != null) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: onOpenChick,
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Chick ${chickLabel ?? ''}'.trim(),
                          style: text.titleSmall),
                    ),
                    Icon(LucideIcons.chevronRight,
                        size: 20, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A round on the Pair Detail screen: title, counts, Open Round, Add Egg.
class ClutchRoundCard extends StatelessWidget {
  final String roundLabel;
  final Clutch clutch;
  final List<Egg> eggs;
  final VoidCallback onOpen;
  final VoidCallback onAddEgg;

  const ClutchRoundCard({
    super.key,
    required this.roundLabel,
    required this.clutch,
    required this.eggs,
    required this.onOpen,
    required this.onAddEgg,
  });

  String get _summary {
    int n(String s) => eggs.where((e) => e.status == s).length;
    final parts = <String>[
      eggs.length == 1 ? '1 egg' : '${eggs.length} eggs',
      if (n('fertile') > 0) '${n('fertile')} fertile',
      if (n('hatched') > 0) '${n('hatched')} hatched',
      if (n('infertile') > 0) '${n('infertile')} infertile',
      if (n('failed') > 0) '${n('failed')} failed',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$roundLabel · Started ${showDate(clutch.startDate)}',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            eggs.isEmpty ? 'No eggs yet' : _summary,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                onPressed: onOpen,
                child: const Text('Open round'),
              ),
              const SizedBox(width: 24),
              TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                onPressed: onAddEgg,
                child: const Text('Add egg'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
