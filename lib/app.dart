import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/kinetic_colors.dart';
import 'core/theme/kinetic_theme.dart';
import 'features/shell/main_shell.dart';
import 'providers/theme_provider.dart';

/// Root application widget.
///
/// Configures:
///   • Full dark + light theme pair from [AppColors] / [KineticColors] palettes
///   • [themeModeProvider] drives [MaterialApp.themeMode] so the toggle button
///     in the shell actually switches themes
///   • JetBrains Mono / Inter typography via [google_fonts]
///   • Launches into [MainShellScreen] (index 3 = LOGS / H₂S Gas Detector Graph)
class H2sDetectorApp extends ConsumerWidget {
  const H2sDetectorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    // Force system UI to match theme
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor:
          isDark ? KineticColors.darkBg : KineticColors.lightBg,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    ));

    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: KineticTheme.lightTheme,
      darkTheme: KineticTheme.darkTheme,
      // Home is the 4-tab shell; index 3 = LOGS (H₂S Gas Detector Graph)
      home: const MainShellScreen(initialIndex: 3),
    );
  }
}
