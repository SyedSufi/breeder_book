import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/providers.dart';
import '../../core/theme/lucide_icons.dart';
import '../../core/widgets/app_chrome.dart';
import '../backup/presentation/backup_flow.dart';
import 'home_screen.dart';

/// Opens the local database once at launch; shows the splash while it opens
/// and a calm failure screen (never resetting data) if it cannot.
final _startupProvider = FutureProvider<void>((ref) async {
  final started = DateTime.now();
  await ref.read(repoProvider).counts();
  // Keep the splash readable instead of flashing.
  final left = const Duration(milliseconds: 700) -
      DateTime.now().difference(started);
  if (!left.isNegative) await Future<void>.delayed(left);
});

class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(_startupProvider).when(
          data: (_) => const HomeScreen(),
          loading: () => const _Splash(),
          error: (_, __) => _OpenFailed(
            onRetry: () => ref.invalidate(_startupProvider),
          ),
        );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: kAppName, trailing: AppBrandMark()),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(LucideIcons.bird,
                      size: 40, color: scheme.onPrimary),
                ),
                const SizedBox(width: 16),
                Text(kAppName,
                    style: text.headlineMedium?.copyWith(
                        color: scheme.primary, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 24),
            Text('Every bird. Every generation.',
                style: text.bodyLarge
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            SizedBox(
              width: 96,
              child: LinearProgressIndicator(
                minHeight: 3,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Text('Your aviary, safely on your device',
                  style: text.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenFailed extends StatelessWidget {
  final VoidCallback onRetry;

  const _OpenFailed({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(
                title: 'Opening your records', trailing: AppBrandMark()),
            const AppNotice(
              message: 'Offline-ready. No account or internet needed.',
            ).padded(const EdgeInsets.fromLTRB(16, 8, 16, 16)),
            _PlainCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('If loading fails', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text("Couldn't open local records. Nothing has been deleted.",
                      style: text.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: onRetry, child: const Text('Retry')),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const RestoreBackupScreen())),
                    child: const Text('Restore a backup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on Widget {
  Widget padded(EdgeInsets p) => Padding(padding: p, child: this);
}

class _PlainCard extends StatelessWidget {
  final Widget child;

  const _PlainCard({required this.child});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      );
}
