import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/lucide_icons.dart';
import '../../core/widgets/app_chrome.dart';
import '../backup/presentation/settings_screen.dart';
import '../birds/presentation/birds_list_screen.dart';
import '../pairs/presentation/pairs_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  // Each tab is rebuilt when selected, so lists always show fresh data.
  Widget _tab(int i) {
    switch (i) {
      case 1:
        return const PairsScreen();
      case 2:
        return const SettingsScreen();
      default:
        return const BirdsListScreen();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(homeTabProvider);
    return Scaffold(
      body: _tab(index),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: index,
        onSelected: (i) => ref.read(homeTabProvider.notifier).state = i,
        destinations: const [
          AppNavDestination(icon: LucideIcons.bird, label: 'Birds'),
          AppNavDestination(icon: LucideIcons.heart, label: 'Pairs'),
          AppNavDestination(icon: LucideIcons.databaseBackup, label: 'Backup'),
        ],
      ),
    );
  }
}
