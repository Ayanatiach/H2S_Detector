import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/constants/app_strings.dart';
import 'providers/evacuation_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/worker_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load or generate a persistent worker UUID
  final workerId = await loadWorkerId();
  final savedLocale = await loadSavedLocale();

  // Initialize Supabase
  // NOTE: Replace the URL and anon key in AppStrings with your project values.
  try {
    await Supabase.initialize(
      url: AppStrings.supabaseUrl,
      publishableKey: AppStrings.supabaseAnonKey,
      debug: false,
    );
  } catch (e) {
    // Supabase init failed (e.g. placeholder credentials) — app runs in
    // offline-only mode. Readings are queued locally until credentials are set.
    debugPrint('⚠️  Supabase init failed (offline mode): $e');
  }

  final container = ProviderContainer(
    overrides: [
      // Inject the resolved worker ID into the provider tree
      workerIdProvider.overrideWithValue(workerId),
      initialLocaleProvider.overrideWithValue(savedLocale),
    ],
  );

  // Start the sync engine now (not lazily on the first save) so readings
  // queued in a previous session upload as soon as a connection exists.
  container.read(syncProvider);
  // Subscribe to evacuation orders from launch, whichever tab is open.
  container.read(evacuationProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const H2sDetectorApp(),
    ),
  );
}
