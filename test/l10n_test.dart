import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:h2s_sentinel/core/constants/app_strings.dart';
import 'package:h2s_sentinel/l10n/app_localizations_en.dart';
import 'package:h2s_sentinel/l10n/app_localizations_hi.dart';
import 'package:h2s_sentinel/l10n/l10n_ext.dart';
import 'package:h2s_sentinel/l10n/localize_message.dart';
import 'package:h2s_sentinel/l10n/localized_labels.dart';
import 'package:h2s_sentinel/models/exposure_status.dart';
import 'package:h2s_sentinel/providers/locale_provider.dart';

Map<String, dynamic> _arb(String lang) => jsonDecode(
        File('lib/l10n/app_$lang.arb').readAsStringSync())
    as Map<String, dynamic>;

Set<String> _placeholders(String s) =>
    RegExp(r'\{(\w+)(?:,[^{}]*(?:\{[^{}]*\}[^{}]*)*)?\}')
        .allMatches(s)
        .map((m) => m.group(1)!)
        .toSet();

void main() {
  group('ARB files', () {
    final en = _arb('en');
    final hi = _arb('hi');
    final keys = en.keys.where((k) => !k.startsWith('@'));

    test('every English string has a Hindi translation and vice versa', () {
      final hiKeys = hi.keys.where((k) => !k.startsWith('@')).toSet();
      expect(hiKeys.difference(keys.toSet()), isEmpty,
          reason: 'Hindi has keys English lacks');
      expect(keys.toSet().difference(hiKeys), isEmpty,
          reason: 'untranslated keys');
    });

    test('Hindi uses the same placeholders as English', () {
      for (final k in keys) {
        final e = _placeholders(en[k] as String)..remove('count');
        final h = _placeholders(hi[k] as String)..remove('count');
        expect(h, e, reason: 'placeholder mismatch in "$k"');
      }
    });

    test('no Hindi string is empty or left as a copy of the English text', () {
      // Brand names, numbers and loan words legitimately match.
      const sameOk = {
        'languageEnglish', 'appName', 'calOk', 'tf15m', 'tf1h', 'tf8h',
        'tf24h', 'limitLine', 'alarmLevel', 'locAccuracy',
        'hotspotAccuracyShort', 'evacDefaultMessage', 'logsTitle',
      };
      for (final k in keys) {
        final h = (hi[k] as String).trim();
        expect(h, isNotEmpty, reason: k);
        if (!sameOk.contains(k)) {
          expect(h, isNot(en[k]), reason: '"$k" not translated');
        }
      }
    });

    test('safety-critical Hindi strings are present', () {
      final l = AppLocalizationsHi();
      expect(l.statusDanger, 'खतरा');
      expect(l.statusSafe, 'सुरक्षित');
      expect(l.noteCritical, contains('10 ppm'));
      expect(l.evacBannerTitle, 'निकासी आदेश');
    });
  });

  group('localizeMessage', () {
    final en = AppLocalizationsEn();
    final hi = AppLocalizationsHi();

    test('translates every message the providers produce', () {
      final messages = <String>[
        AppStrings.lowLightWarning,
        AppStrings.errorAnalysis,
        AppStrings.baselineRejected,
        AppStrings.errorCameraPermission,
        'Camera access permanently denied. Enable it in Settings > H₂S Detector.',
        'Camera permission is required to scan dosimeter strips.',
        'Camera permission denied. Grant access in device Settings.',
        'No camera hardware found on this device.',
        'Camera error (x): y',
        'Local storage unavailable — reading not queued',
        'Cloud sync not configured — 3 reading(s) stored locally',
        'Offline — showing your readings only',
        'Could not load team readings',
        'Cloud connection not configured — the order was NOT sent.',
        'No network connection — the order was NOT sent. Use your radio or site alarm.',
        'Broadcast failed — the order was NOT sent (boom).',
        'Cloud connection not configured.',
        'Could not clear the order (boom).',
        'Evacuation feed unavailable: boom',
        'Evacuation order broadcast to all connected workers.',
      ];
      for (final m in messages) {
        expect(localizeMessage(en, m), isNot(equals('')), reason: m);
        final h = localizeMessage(hi, m);
        expect(h, isNot(m), reason: 'no Hindi for: $m');
        expect(RegExp(r'[ऀ-ॿ]').hasMatch(h), isTrue,
            reason: 'not Devanagari: $h');
      }
    });

    test('unknown text is passed through, not lost', () {
      expect(localizeMessage(hi, 'something new'), 'something new');
    });

    test('technical detail is dropped from translated errors', () {
      final h = localizeMessage(hi, 'Broadcast failed — the order was NOT sent (SocketException: x)');
      expect(h, isNot(contains('SocketException')));
    });
  });

  group('labels', () {
    test('exposure statuses are localized', () {
      final hi = AppLocalizationsHi();
      expect(ExposureStatus.critical.localizedLabel(hi), 'खतरा');
      expect(ExposureStatus.safe.localizedShortLabel(hi), 'सुरक्षित');
      expect(ExposureStatus.warning.localizedNote(hi), contains('10 ppm'));
      expect(ExposureStatus.warning.localizedLabel(AppLocalizationsEn()),
          'ELEVATED');
    });
  });

  group('locale choice', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('switching to Hindi is remembered, system clears it', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(localeProvider), isNull);

      await c.read(localeProvider.notifier).setLocale(const Locale('hi'));
      expect(c.read(localeProvider), const Locale('hi'));
      expect(await loadSavedLocale(), const Locale('hi'));

      await c.read(localeProvider.notifier).setLocale(null);
      expect(c.read(localeProvider), isNull);
      expect(await loadSavedLocale(), isNull);
    });

    test('an unsupported language is ignored', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(localeProvider.notifier).setLocale(const Locale('fr'));
      expect(c.read(localeProvider), isNull);
    });

    test('a saved but now-unsupported language is not restored', () async {
      SharedPreferences.setMockInitialValues({AppStrings.prefLocale: 'fr'});
      expect(await loadSavedLocale(), isNull);
    });
  });

  group('app localization', () {
    Widget app(Locale? locale) => MaterialApp(
          locale: locale,
          supportedLocales: supportedAppLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Builder(
              builder: (c) => Text(c.l10n.navZones, key: const Key('t'))),
        );

    testWidgets('renders Hindi', (t) async {
      await t.pumpWidget(app(const Locale('hi')));
      expect(find.text('क्षेत्र'), findsOneWidget);
    });

    testWidgets('renders English', (t) async {
      await t.pumpWidget(app(const Locale('en')));
      expect(find.text('ZONES'), findsOneWidget);
    });

    testWidgets('a phone in an unsupported language gets English', (t) async {
      await t.pumpWidget(app(const Locale('fr')));
      expect(find.text('ZONES'), findsOneWidget);
    });

    testWidgets('without delegates the helper falls back to English',
        (t) async {
      await t.pumpWidget(MaterialApp(
          home: Builder(builder: (c) => Text(c.l10n.navTeam))));
      expect(find.text('TEAM'), findsOneWidget);
    });
  });
}
