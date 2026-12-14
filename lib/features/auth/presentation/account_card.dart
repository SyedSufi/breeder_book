import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/helpers.dart';
import '../data/auth_repository.dart';
import 'auth_providers.dart';
import 'login_screen.dart';

/// Settings entry: sign in / create account, or show the account and sign out.
class AccountCard extends ConsumerWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final user = ref.watch(authUserProvider).valueOrNull;

    if (user != null) {
      return AppSurfaceCard(
        child: ListTile(
          leading: Icon(Icons.account_circle_outlined, color: scheme.onSurfaceVariant),
          title: Text(
            user.email ?? 'Signed in',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: const Text('Signed in'),
          trailing: TextButton(
            onPressed: () async {
              try {
                await ref.read(authRepositoryProvider).signOut();
              } on AuthFailure catch (e) {
                if (context.mounted) snack(context, e.message);
              }
            },
            child: const Text('Sign out'),
          ),
        ),
      );
    }

    return AppSurfaceCard(
      child: ListTile(
        leading: Icon(Icons.account_circle_outlined, color: scheme.onSurfaceVariant),
        title: const Text('Account'),
        subtitle: const Text('Optional. Sign in or create an account'),
        trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        onTap: () => Navigator.of(context).push(
          AppMotion.fadeRoute<bool>(const LoginScreen()),
        ),
      ),
    );
  }
}
