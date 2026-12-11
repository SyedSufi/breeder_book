import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/repository.dart';
import 'services/backup_service.dart';

final repoProvider = Provider<Repo>((ref) => Repo());

final backupServiceProvider = Provider<BackupService>((ref) => BackupService());

/// Selected bottom-navigation tab (0 Birds, 1 Pairs, 2 Backup). A provider so
/// screens like the empty Birds list can send people to the Backup tab.
final homeTabProvider = StateProvider<int>((ref) => 0);

/// True when the device has no network. Informational only: the app never
/// needs internet to add or view birds.
final offlineProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  bool off(List<ConnectivityResult> r) =>
      r.isEmpty || r.every((e) => e == ConnectivityResult.none);
  yield off(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(off);
});
