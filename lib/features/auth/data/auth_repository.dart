import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/auth/auth_config.dart';

/// Signed-in account as the UI sees it (no Supabase types leak out).
class AppUser {
  final String id;
  final String? email;

  const AppUser({required this.id, this.email});
}

/// Readable auth failure; [message] is safe to show to the user.
class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Auth backend contract. Swap the implementation without touching screens.
abstract class AuthRepository {
  bool get isAvailable;
  AppUser? get currentUser;
  Stream<AppUser?> get changes;

  /// Returns true if the session is active; false if email confirmation is needed.
  Future<bool> signUp({required String email, required String password});
  Future<void> signIn({required String email, required String password});
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  sb.GoTrueClient? get _auth {
    if (!isAuthConfigured) return null;
    try {
      return sb.Supabase.instance.client.auth;
    } catch (_) {
      return null; // initialize() failed or was skipped
    }
  }

  @override
  bool get isAvailable => _auth != null;

  static AppUser? _map(sb.User? u) =>
      u == null ? null : AppUser(id: u.id, email: u.email);

  @override
  AppUser? get currentUser => _map(_auth?.currentUser);

  @override
  Stream<AppUser?> get changes =>
      _auth?.onAuthStateChange.map((s) => _map(s.session?.user)) ??
      const Stream.empty();

  Future<T> _run<T>(Future<T> Function(sb.GoTrueClient auth) body) async {
    final auth = _auth;
    if (auth == null) {
      throw const AuthFailure('Accounts are not set up in this build.');
    }
    try {
      return await body(auth);
    } on sb.AuthRetryableFetchException {
      throw const AuthFailure(_offlineMessage);
    } on sb.AuthUnknownException {
      throw const AuthFailure(_offlineMessage);
    } on sb.AuthException catch (e) {
      throw AuthFailure(_friendly(e.message));
    } catch (_) {
      throw const AuthFailure(_offlineMessage);
    }
  }

  static const _offlineMessage =
      'Could not reach the server. Check your internet and try again. The app still works offline.';

  static String _friendly(String m) {
    final l = m.toLowerCase();
    if (l.contains('invalid login')) return 'Wrong email or password.';
    if (l.contains('already registered') || l.contains('already been')) {
      return 'This email already has an account. Try signing in.';
    }
    if (l.contains('not confirmed')) {
      return 'Please confirm your email first (check your inbox).';
    }
    if (l.contains('rate limit') || l.contains('too many')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    return m;
  }

  @override
  Future<bool> signUp({required String email, required String password}) =>
      _run((a) async {
        final r = await a.signUp(email: email.trim(), password: password);
        return r.session != null;
      });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _run(
          (a) => a.signInWithPassword(email: email.trim(), password: password));

  @override
  Future<void> sendPasswordReset(String email) =>
      _run((a) => a.resetPasswordForEmail(email.trim()));

  @override
  Future<void> signOut() => _run((a) => a.signOut());
}
