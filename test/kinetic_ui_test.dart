import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:geolocator/geolocator.dart';
import 'package:h2s_sentinel/core/theme/kinetic_colors.dart';
import 'package:h2s_sentinel/features/map/providers/facility_map_provider.dart';
import 'package:h2s_sentinel/models/dosimeter_reading.dart';
import 'package:h2s_sentinel/models/exposure_status.dart';
import 'package:h2s_sentinel/providers/readings_provider.dart';
import 'package:h2s_sentinel/providers/sync_provider.dart';
import 'package:h2s_sentinel/core/theme/kinetic_theme.dart';
import 'package:h2s_sentinel/providers/theme_provider.dart';
import 'package:h2s_sentinel/providers/worker_provider.dart';
import 'package:h2s_sentinel/features/team/providers/team_provider.dart';
import 'package:h2s_sentinel/features/team/views/team_safety_screen.dart';
import 'package:h2s_sentinel/features/dashboard/views/gas_detector_graph_screen.dart';
import 'package:h2s_sentinel/features/shell/main_shell.dart';

import 'package:google_fonts/google_fonts.dart';

final _overrides = [
  workerIdProvider.overrideWithValue('TEST-OP-01'),
  supabaseServiceProvider.overrideWithValue(null),
  readingsHistoryProvider
      .overrideWith((ref) => ReadingsHistoryNotifier(persist: false)),
  locationSourceProvider.overrideWithValue(const _NoLocation()),
];

class _NoLocation implements LocationSource {
  const _NoLocation();
  @override
  Future<bool> isServiceEnabled() async => false;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;
  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.denied;
  @override
  Stream<Position> positions() => const Stream.empty();
  @override
  Future<Position?> currentPosition() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Kinetic Theme & Design Tokens Tests', () {
    testWidgets(
        'Dark theme configured with OLED void surfaces & high-impact accents',
        (tester) async {
      final dark = KineticTheme.darkTheme;
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, KineticColors.darkBg);
      expect(dark.colorScheme.primary, KineticColors.blazeOrange);
      expect(dark.colorScheme.secondary, KineticColors.electricCyan);
      expect(dark.colorScheme.error, KineticColors.dangerRed);
    });

    testWidgets('Light theme configured with high-contrast surfaces',
        (tester) async {
      final light = KineticTheme.lightTheme;
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, KineticColors.lightBg);
      expect(light.colorScheme.primary, KineticColors.blazeOrange);
    });

    test('themeModeProvider toggles between dark and light', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.dark);
      container.read(themeModeProvider.notifier).toggleTheme();
      expect(container.read(themeModeProvider), ThemeMode.light);
      container.read(themeModeProvider.notifier).toggleTheme();
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });
  });

  group('Team roster from real readings', () {
    DosimeterReading r(String id, String worker, double ppm, ExposureStatus st,
            {int minAgo = 5}) =>
        DosimeterReading(
          id: id,
          workerId: worker,
          deltaE: 1,
          estimatedPpm: ppm,
          status: st,
          labL: 90,
          labA: 0,
          labB: 5,
          createdAt: DateTime.now().subtract(Duration(minutes: minAgo)),
        );

    test('lists only workers with real scans; no invented roster', () {
      final container = ProviderContainer(overrides: [
        workerIdProvider.overrideWithValue('me-0000'),
        supabaseServiceProvider.overrideWithValue(null),
        readingsHistoryProvider
            .overrideWith((ref) => ReadingsHistoryNotifier(persist: false)),
      ]);
      addTearDown(container.dispose);

      final empty = container.read(teamProvider);
      expect(empty.members, isEmpty);
      expect(empty.isCloudAvailable, isFalse);

      final history = container.read(readingsHistoryProvider.notifier);
      history.add(r('a', 'me-0000', 0.4, ExposureStatus.safe, minAgo: 60));
      history.add(r('b', 'me-0000', 2.5, ExposureStatus.warning, minAgo: 10));
      // Older than the 12 h shift window: ignored
      history.add(r('c', 'me-0000', 50, ExposureStatus.critical,
          minAgo: 13 * 60));

      final state = container.read(teamProvider);
      expect(state.members.length, 1);
      final me = state.members.single;
      expect(me.isCurrentUser, isTrue);
      expect(me.label, 'WRK-ME00');
      expect(me.latestPpm, 2.5);
      expect(me.peakPpm, 2.5);
      expect(me.scanCount, 2);
      expect(me.status, ExposureStatus.warning);
      expect(state.warningCount, 1);
      expect(state.safeCount, 0);

      container.read(teamProvider.notifier).setFilter(TeamFilter.safe);
      expect(container.read(teamProvider).filteredMembers, isEmpty);
    });
  });

  group('Kinetic UI Widget Tests', () {
    testWidgets(
        'TeamSafetyScreen renders header, metrics, and workers in Dark theme',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides,
          child: MaterialApp(
            theme: KineticTheme.darkTheme,
            home: const TeamSafetyScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TEAM SAFETY'), findsOneWidget);
      expect(find.text('LAST 12 H'), findsOneWidget);
      expect(find.text('THIS DEVICE ONLY'), findsOneWidget);
      expect(find.text('SCANNED THIS SHIFT'), findsOneWidget);
      expect(find.text('0 Workers'), findsOneWidget);
      expect(find.textContaining('No scans in the last 12 hours'),
          findsOneWidget);
      // The fictional roster is gone.
      expect(find.text('D. Vance'), findsNothing);
      expect(find.text('RAD-NET LIVE'), findsNothing);
    });

    testWidgets(
        'GasDetectorGraphScreen renders concentration hero card and diagnostics',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides,
          child: MaterialApp(
            theme: KineticTheme.darkTheme,
            home: const GasDetectorGraphScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('H2S GAS DETECTOR'), findsOneWidget);
      expect(find.text('HYDROGEN SULFIDE [H₂S]'), findsOneWidget);
      expect(find.text('CONCENTRATION TREND'), findsOneWidget);
      expect(find.text('SCANS (12H)'), findsOneWidget);
      expect(find.text('PEAK (12H)'), findsOneWidget);
      expect(find.text('CLOUD SYNC'), findsOneWidget);
      expect(find.text('CALIBRATION'), findsOneWidget);
      expect(find.text('NO READING'), findsOneWidget);
    });

    testWidgets('MainShellScreen renders 4 docked athletic navigation tabs',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides,
          child: MaterialApp(
            theme: KineticTheme.darkTheme,
            home: const MainShellScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ZONES'), findsOneWidget);
      expect(find.text('SCAN'), findsOneWidget);
      expect(find.text('TEAM'), findsOneWidget);
      expect(find.text('LOGS'), findsOneWidget);

      // Tap TEAM tab
      await tester.tap(find.text('TEAM'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('TEAM SAFETY'), findsOneWidget);

      // Tap LOGS tab
      await tester.tap(find.text('LOGS'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('CONCENTRATION TREND'), findsOneWidget);
    });
  });
}
