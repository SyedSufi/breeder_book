import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import 'backup_providers.dart';

/// Runs the auto cloud backup while the app is open: once at start and every
/// time the app returns to the foreground. Silent; failures are ignored.
class AutoBackupHost extends ConsumerStatefulWidget {
  final Widget child;

  const AutoBackupHost({super.key, required this.child});

  @override
  ConsumerState<AutoBackupHost> createState() => _AutoBackupHostState();
}

class _AutoBackupHostState extends ConsumerState<AutoBackupHost>
    with WidgetsBindingObserver {
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _run();
  }

  Future<void> _run() async {
    if (_running) return;
    _running = true;
    try {
      final done = await ref
          .read(cloudBackupServiceProvider)
          .autoBackupIfNeeded(ref.read(repoProvider));
      if (done && mounted) ref.invalidate(cloudInfoProvider);
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
