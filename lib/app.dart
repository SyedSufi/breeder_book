import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'features/backup/presentation/auto_backup_host.dart';
import 'features/shell/home_screen.dart';

class BreederApp extends StatelessWidget {
  const BreederApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppDarkTheme(),
      themeMode: ThemeMode.system,
      builder: (context, child) => AutoBackupHost(child: child!),
      home: const HomeScreen(),
    );
  }
}
