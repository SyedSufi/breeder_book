import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_pref.dart';
import 'features/backup/presentation/auto_backup_host.dart';
import 'features/shell/startup_gate.dart';

class BreederApp extends ConsumerWidget {
  const BreederApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppDarkTheme(),
      themeMode: ref.watch(themeModeProvider),
      builder: (context, child) => AutoBackupHost(child: child!),
      home: const StartupGate(),
    );
  }
}
