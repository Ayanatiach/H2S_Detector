import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import 'kinetic_colors.dart';

/// Neutral colours that follow the app's light / dark setting.
///
/// [AppColors] is a fixed dark palette, so screens built on it ignored the
/// theme toggle (OPEN-12). Status colours (safe / warning / critical) are the
/// same in both themes and stay in [AppColors].
class AppPalette {
  const AppPalette._({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
  });

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;

  static const dark = AppPalette._(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceVariant: AppColors.surfaceVariant,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textDisabled: AppColors.textDisabled,
  );

  static const light = AppPalette._(
    background: KineticColors.lightBg,
    surface: KineticColors.lightCard,
    surfaceVariant: KineticColors.lightCardAlt,
    border: KineticColors.lightBorder,
    textPrimary: KineticColors.lightTextPrimary,
    textSecondary: KineticColors.lightTextSecondary,
    textDisabled: KineticColors.lightTextMuted,
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light ? light : dark;
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);
}
