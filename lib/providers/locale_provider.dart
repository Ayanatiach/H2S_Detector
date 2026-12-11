import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_strings.dart';

/// Languages the app is translated into.
const supportedAppLocales = <Locale>[Locale('en'), Locale('hi')];

/// The language the worker picked on the profile screen, or null to follow
/// the phone's language (English if the phone's language isn't supported).
///
/// Loaded before `runApp` (see [loadSavedLocale]) so the first frame is
/// already in the right language instead of flashing English.
final initialLocaleProvider = Provider<Locale?>((ref) => null);

final localeProvider =
    StateNotifierProvider<LocaleNotifier, Locale?>((ref) {
  return LocaleNotifier(ref.watch(initialLocaleProvider));
});

class LocaleNotifier extends StateNotifier<Locale?> {
  LocaleNotifier(super.initial, {this.persist = true});

  /// Tests turn this off to avoid touching SharedPreferences.
  final bool persist;

  /// Switch language; null means "follow the phone".
  Future<void> setLocale(Locale? locale) async {
    if (locale != null &&
        !supportedAppLocales
            .any((l) => l.languageCode == locale.languageCode)) {
      return;
    }
    state = locale == null ? null : Locale(locale.languageCode);
    if (!persist) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final chosen = state;
      if (chosen == null) {
        await prefs.remove(AppStrings.prefLocale);
      } else {
        await prefs.setString(AppStrings.prefLocale, chosen.languageCode);
      }
    } catch (_) {
      // Storage unavailable: the choice still applies for this session.
    }
  }
}

/// Reads the saved language choice. Null when none was saved or the saved
/// value is no longer supported.
Future<Locale?> loadSavedLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(AppStrings.prefLocale);
    if (code == null) return null;
    for (final l in supportedAppLocales) {
      if (l.languageCode == code) return l;
    }
  } catch (_) {}
  return null;
}
