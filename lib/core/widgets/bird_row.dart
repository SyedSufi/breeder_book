import 'package:flutter/material.dart';

import '../models/models.dart';
import '../utils.dart';
import 'helpers.dart';

/// "Bird row" from the design: 64 px photo, ring + year, species, sex/age, status.
class BirdRow extends StatelessWidget {
  final Bird bird;
  final VoidCallback onTap;

  const BirdRow({super.key, required this.bird, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final speciesLine = [
      if (bird.speciesName != null) bird.speciesName!,
      if (bird.mutationName != null) bird.mutationName!,
    ].join(' · ');
    final detailLine = [
      if (bird.gender != 'unknown') cap(bird.gender),
      if (ageLabel(bird.hatchDate).isNotEmpty) ageLabel(bird.hatchDate),
    ].join(' · ');

    return AppSurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          BirdPhoto(bird: bird),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        bird.ringNo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (bird.ringYear != null)
                      Text('${bird.ringYear}', style: muted),
                  ],
                ),
                const SizedBox(height: 3),
                if (speciesLine.isNotEmpty)
                  Text(speciesLine,
                      style: text.bodySmall?.copyWith(color: scheme.onSurface)),
                if (detailLine.isNotEmpty) Text(detailLine, style: muted),
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(
                      text: cap(bird.status),
                      color: birdStatusColor(bird.status)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
