import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/services/app_prefs.dart';
import '../../../core/services/cloud_backup_service.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../birds/presentation/birds_providers.dart';
import '../../pairs/presentation/pairs_providers.dart';
import '../../species/presentation/species_providers.dart';

final countsProvider =
    FutureProvider.autoDispose<Map<String, int>>((ref) async {
  return ref.watch(repoProvider).counts();
});

final cloudBackupServiceProvider =
    Provider<CloudBackupService>((ref) => CloudBackupService());

/// Auto cloud backup switch (persisted in [AppPrefs]).
final autoBackupEnabledProvider =
    StateProvider<bool>((ref) => AppPrefs.autoBackup);

/// Latest backup on the server for the signed-in user (null = none / signed out).
final cloudInfoProvider =
    FutureProvider.autoDispose<CloudBackupInfo?>((ref) async {
  final user = ref.watch(authUserProvider).valueOrNull;
  if (user == null) return null;
  return ref.watch(cloudBackupServiceProvider).latest();
});

void invalidateAfterRestore(WidgetRef ref) {
  ref.invalidate(countsProvider);
  ref.invalidate(birdsListProvider);
  ref.invalidate(pairsListProvider);
  ref.invalidate(speciesCatalogProvider);
  ref.invalidate(speciesListProvider);
}
