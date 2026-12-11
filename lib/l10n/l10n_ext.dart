import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

/// `context.l10n.someString`. Falls back to English when the widget tree has
/// no localisation delegates (plain `MaterialApp` in tests), so a screen can
/// always be pumped on its own.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this) ?? AppLocalizationsEn();
}
