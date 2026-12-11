import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/repository.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import 'birds_providers.dart';

/// 3-generation family tree from the design: current bird, parents, then the
/// four grandparents, joined by thin teal connectors. Registered birds open on tap.
class PedigreeTree extends ConsumerWidget {
  final Bird root;
  final void Function(Bird bird) onOpen;

  const PedigreeTree({super.key, required this.root, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTree = ref.watch(birdPedigreeProvider(root.id!));

    return asyncTree.when(
      loading: () => const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => SizedBox(height: 80, child: Center(child: Text('$e'))),
      data: (tree) {
        final father = tree.father;
        final mother = tree.mother;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PedCard(
              title: root.ringYearLabel,
              subtitle:
                  'Current bird · ${root.speciesName ?? 'Unknown species'}',
              current: true,
            ),
            const _Connector(groups: 1),
            Row(
              children: [
                Expanded(child: _parent(father, 'Father')),
                const SizedBox(width: 12),
                Expanded(child: _parent(mother, 'Mother')),
              ],
            ),
            const _Connector(groups: 2),
            Builder(builder: (context) {
              final grands = [
                father?.father,
                father?.mother,
                mother?.father,
                mother?.mother,
              ];
              return Row(
                children: [
                  for (var i = 0; i < grands.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _grand(grands[i])),
                  ],
                ],
              );
            }),
          ],
        );
      },
    );
  }

  String _state(PedNode? n) {
    if (n?.bird != null) return 'Registered';
    if ((n?.ringText ?? '').isNotEmpty) return 'Not in list';
    return 'Unknown';
  }

  Widget _parent(PedNode? n, String role) {
    final bird = n?.bird;
    final manual = (n?.ringText ?? '').isNotEmpty;
    return _PedCard(
      title: bird?.ringYearLabel ?? (manual ? n!.ringText! : '?'),
      subtitle: '$role · ${_state(n)}',
      onTap: bird == null ? null : () => onOpen(bird),
    );
  }

  Widget _grand(PedNode? n) {
    final bird = n?.bird;
    final manual = (n?.ringText ?? '').isNotEmpty;
    return _PedCard(
      title: bird?.ringNo ?? (manual ? n!.ringText! : '?'),
      subtitle: _state(n),
      small: true,
      onTap: bird == null ? null : () => onOpen(bird),
    );
  }
}

class _PedCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool current;
  final bool small;
  final VoidCallback? onTap;

  const _PedCard({
    required this.title,
    required this.subtitle,
    this.current = false,
    this.small = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(small ? AppRadii.md : 16);
    return Material(
      color: current ? scheme.primaryContainer : scheme.surface,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: small ? 84 : 0),
          padding: EdgeInsets.all(small ? 8 : 16),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: current
                ? null
                : Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment:
                small ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (small ? text.labelMedium : text.titleMedium)?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: current ? scheme.onPrimaryContainer : scheme.onSurface,
                ),
              ),
              SizedBox(height: small ? 12 : 8),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(
                  fontSize: small ? 10 : 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Joins each of [groups] parents (top) to its two children (bottom).
class _Connector extends StatelessWidget {
  final int groups;

  const _Connector({required this.groups});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary.withValues(alpha: 0.6);
    return SizedBox(
      height: 20,
      child: CustomPaint(
        painter: _ConnectorPainter(groups, color),
        size: const Size(double.infinity, 20),
      ),
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  final int groups;
  final Color color;

  _ConnectorPainter(this.groups, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final w = size.width;
    final mid = size.height / 2;
    for (var g = 0; g < groups; g++) {
      final parentX = w * (g + 0.5) / groups;
      final offset = w / (groups * 4);
      final left = parentX - offset;
      final right = parentX + offset;
      canvas.drawLine(Offset(parentX, 0), Offset(parentX, mid), paint);
      canvas.drawLine(Offset(left, mid), Offset(right, mid), paint);
      canvas.drawLine(Offset(left, mid), Offset(left, size.height), paint);
      canvas.drawLine(Offset(right, mid), Offset(right, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_ConnectorPainter old) =>
      old.groups != groups || old.color != color;
}
