import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/lucide_icons.dart';
import '../utils.dart';
import 'helpers.dart';

IconData eggStatusIcon(String status) {
  switch (status) {
    case 'fertile':
      return LucideIcons.circleCheck;
    case 'infertile':
      return LucideIcons.ban;
    case 'failed':
      return LucideIcons.circleX;
    case 'hatched':
      return LucideIcons.baby;
    default:
      return LucideIcons.egg;
  }
}

Color eggStatusColor(BuildContext context, String status) {
  final scheme = Theme.of(context).colorScheme;
  switch (status) {
    case 'fertile':
      return scheme.primary;
    case 'infertile':
      return scheme.onSurfaceVariant;
    case 'failed':
      return scheme.error;
    case 'hatched':
      return scheme.primary;
    default:
      return scheme.tertiary;
  }
}

class EggAction {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  const EggAction({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });
}

/// Bottom sheet listing egg actions; [actions] built by the screen.
Future<void> showEggActionsSheet(
  BuildContext context, {
  required int eggNumber,
  required List<EggAction> actions,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (ctx) {
      void run(VoidCallback action) {
        Navigator.pop(ctx);
        action();
      }

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Egg $eggNumber',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final a in actions)
                ListTile(
                  leading: Icon(
                    a.icon,
                    color: a.destructive ? Colors.red : null,
                  ),
                  title: Text(
                    a.title,
                    style: a.destructive
                        ? const TextStyle(color: Colors.red)
                        : null,
                  ),
                  subtitle: a.subtitle == null ? null : Text(a.subtitle!),
                  onTap: () => run(a.onTap),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class EggListTile extends StatelessWidget {
  final int number;
  final Egg egg;
  final String? dueIso;
  final VoidCallback onTap;

  const EggListTile({
    super.key,
    required this.number,
    required this.egg,
    required this.onTap,
    this.dueIso,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dueSoon = isDueSoon(dueIso);
    final ink = eggStatusColor(context, egg.status);
    final sub = [
      'Laid ${showDate(egg.layDate)}',
      cap(egg.status),
      if (egg.status == 'hatched' && egg.hatchDate != null)
        'on ${showDate(egg.hatchDate)}',
      if (dueIso != null) 'due ${showDate(dueIso)}',
      if (dueSoon) _dueLabel(daysUntil(dueIso)!),
    ].join(' · ');
    return Material(
      color: dueSoon ? scheme.tertiaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(eggStatusIcon(egg.status), size: 20, color: ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Egg $number', style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: text.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(
                egg.chickBirdId != null
                    ? LucideIcons.bird
                    : LucideIcons.ellipsisVertical,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ClutchRoundCard extends StatelessWidget {
  final String roundLabel;
  final Clutch clutch;
  final List<Egg> eggs;
  final String? Function(Egg egg) dueDateFor;
  final VoidCallback onAddEgg;
  final VoidCallback onDeleteRound;
  final void Function(Egg egg, int number) onEggTap;

  const ClutchRoundCard({
    super.key,
    required this.roundLabel,
    required this.clutch,
    required this.eggs,
    required this.dueDateFor,
    required this.onAddEgg,
    required this.onDeleteRound,
    required this.onEggTap,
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
    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$roundLabel · Started ${showDate(clutch.startDate)}',
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Round options',
                icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                color: scheme.onSurfaceVariant,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () async {
                  final v = await showOptionSheet<String>(
                    context,
                    title: roundLabel,
                    options: const [
                      SheetOption<String>(
                        value: 'delete',
                        label: 'Delete round',
                        icon: LucideIcons.trash2,
                        destructive: true,
                      ),
                    ],
                  );
                  if (v == 'delete') onDeleteRound();
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            eggs.isEmpty ? 'No eggs yet' : _summary,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (eggs.isNotEmpty) const SizedBox(height: 8),
          for (var i = 0; i < eggs.length; i++)
            EggListTile(
              number: i + 1,
              egg: eggs[i],
              dueIso: dueDateFor(eggs[i]),
              onTap: () => onEggTap(eggs[i], i + 1),
            ),
          TextButton(onPressed: onAddEgg, child: const Text('+ Add Egg')),
        ],
      ),
    );
  }
}

String _dueLabel(int days) {
  if (days < 0) return 'overdue ${-days}d';
  if (days == 0) return 'due today!';
  return 'due in ${days}d';
}
