import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/repository.dart';
import 'services/backup_service.dart';

final repoProvider = Provider<Repo>((ref) => Repo());

final backupServiceProvider = Provider<BackupService>((ref) => BackupService());

/// Selected bottom-navigation tab (0 Birds, 1 Pairs, 2 Backup). A provider so
/// screens like the empty Birds list can send people to the Backup tab.
final homeTabProvider = StateProvider<int>((ref) => 0);
