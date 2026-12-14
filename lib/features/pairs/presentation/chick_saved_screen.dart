import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/photo_store.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/lucide_icons.dart';
import '../../../core/utils.dart';
import '../../../core/widgets/app_chrome.dart';
import '../../../core/widgets/egg_clutch_widgets.dart';
import '../../../core/widgets/helpers.dart';
import '../../../core/widgets/section_chrome.dart';
import '../../birds/presentation/bird_detail_screen.dart';
import '../../birds/presentation/birds_providers.dart';

/// Shown after "Hatch + Add Chick" saved: the new bird and its linked egg.
class ChickSavedScreen extends ConsumerWidget {
  final int chickId;
  final String eggLabel;

  const ChickSavedScreen({
    super.key,
    required this.chickId,
    required this.eggLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncBird = ref.watch(birdProvider(chickId));
    // The chick was deleted from its detail page: this page no longer applies.
    if (asyncBird.hasValue && asyncBird.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Several rebuilds can queue this callback; pop only once.
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          Navigator.pop(context);
        }
      });
    }
    final bird = asyncBird.valueOrNull;
    final tree = ref.watch(birdPedigreeProvider(chickId)).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    Widget body;
    if (bird == null) {
      body = const AppLoadingBody();
    } else {
      final has = PhotoStore.exists(bird.photoFile);
      final line1 = [
        bird.speciesName ?? 'Unknown species',
        bird.gender == 'unknown' ? 'Unknown gender' : cap(bird.gender),
        if (bird.hatchDate != null) 'Hatched ${showDate(bird.hatchDate)}',
      ].join(' · ');
      final line2 = [
        if (tree?.father?.bird != null) 'Father ${tree!.father!.bird!.ringNo}',
        if (tree?.mother?.bird != null) 'Mother ${tree!.mother!.bird!.ringNo}',
        if ((bird.cage ?? '').isNotEmpty) 'Cage ${bird.cage}',
      ].join(' · ');
      final items = <Widget>[
        const AppNotice(
          icon: LucideIcons.circleCheck,
          message: 'Bird saved, egg marked Hatched and linked.',
        ),
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bird.ringYearLabel, style: text.titleMedium),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 321 / 216,
                  child: has
                      ? Image.file(File(PhotoStore.pathOf(bird.photoFile!)),
                          fit: BoxFit.cover)
                      : Container(
                          color: scheme.primaryContainer,
                          child: Icon(LucideIcons.bird,
                              size: 64, color: scheme.primary),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(line1, style: muted),
              if (line2.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(line2, style: muted),
              ],
            ],
          ),
        ),
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          onTap: () => Navigator.of(context).push(
            AppMotion.fadeRoute<void>(BirdDetailScreen(birdId: chickId)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eggLabel,
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: EggStatusChip(status: 'hatched'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Linked chick', style: text.titleSmall),
                        const SizedBox(height: 4),
                        Text(bird.ringYearLabel,
                            style: text.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronRight,
                      color: scheme.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ];
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, i) => items[i],
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Chick saved',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(child: body),
            AppStickyActions(
              children: [
                FilledButton(
                  onPressed: bird == null
                      ? null
                      : () => Navigator.of(context).push(
                            AppMotion.fadeRoute<void>(
                                BirdDetailScreen(birdId: chickId)),
                          ),
                  child: Text('Open ${bird?.ringNo ?? 'bird'}'),
                ),
                TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Back to round'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
