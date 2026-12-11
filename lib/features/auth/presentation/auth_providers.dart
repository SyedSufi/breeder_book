import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => SupabaseAuthRepository());

/// Current account, or null when signed out / accounts unavailable.
final authUserProvider = StreamProvider<AppUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.changes;
});
