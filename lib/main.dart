import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/auth/auth_config.dart';
import 'core/db/database.dart';
import 'core/services/app_prefs.dart';
import 'core/services/photo_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phone layout only: keep portrait even when auto-rotate is on.
  await SystemChrome.setPreferredOrientations(
      const [DeviceOrientation.portraitUp]);
  await PhotoStore.init();
  await AppPrefs.init();
  await AppDatabase.instance.db; // open (and create/migrate) the database
  if (isAuthConfigured) {
    try {
      // Needs no network at start-up; a cached session is restored locally.
      await Supabase.initialize(
          url: kSupabaseUrl, publishableKey: kSupabaseAnonKey);
    } catch (_) {
      // Accounts stay unavailable; the offline app must still open.
    }
  }
  runApp(const ProviderScope(child: BreederApp()));
}
