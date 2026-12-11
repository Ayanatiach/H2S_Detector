import 'dart:io';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'package:h2s_sentinel/core/constants/app_strings.dart';
import 'package:h2s_sentinel/core/constants/exposure_thresholds.dart';
import 'package:h2s_sentinel/core/vision/delta_e_calculator.dart';
import 'package:h2s_sentinel/core/vision/lighting_analyzer.dart';
import 'package:h2s_sentinel/features/dashboard/views/gas_detector_graph_screen.dart';
import 'package:h2s_sentinel/features/scanner/scan_result_screen.dart';
import 'package:h2s_sentinel/features/scanner/scanner_overlay.dart';
import 'package:h2s_sentinel/features/shell/main_shell.dart';
import 'package:h2s_sentinel/features/sync/offline_queue_service.dart';
import 'package:h2s_sentinel/features/sync/supabase_service.dart';
import 'package:h2s_sentinel/models/dosimeter_reading.dart';
import 'package:h2s_sentinel/models/exposure_status.dart';
import 'package:h2s_sentinel/providers/baseline_provider.dart';
import 'package:h2s_sentinel/providers/readings_provider.dart';
import 'package:h2s_sentinel/providers/scan_provider.dart';
import 'package:h2s_sentinel/providers/worker_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Synthetic Image → ROI → CIELAB → ΔE pipeline (the app\'s own)', () {
    // Previously this group tested CIELabEngine, a duplicate pipeline the
    // app never used. These go through decodeAndSampleFrame + DeltaECalculator
    // exactly as ScanNotifier does.
    Uint8List solid(int r, int g, int b) {
      final image = img.Image(width: 120, height: 120);
      img.fill(image, color: img.ColorRgb8(r, g, b));
      return Uint8List.fromList(img.encodeJpg(image, quality: 100));
    }

    // "Calibrate" on a clean off-white strip, like the app does.
    final cleanFrame = decodeAndSampleFrame(solid(245, 243, 236));
    final baseline = DeltaECalculator.computeBaseline(cleanFrame.roi);

    DeltaEResult scan(int r, int g, int b) => DeltaECalculator.compute(
          decodeAndSampleFrame(solid(r, g, b)).roi,
          baselineL: baseline.l,
          baselineA: baseline.a,
          baselineB: baseline.b,
        );

    test('Clean strip is a plausible baseline and scans as SAFE', () {
      expect(
          ExposureThresholds.isPlausibleBaseline(
              baseline.l, baseline.a, baseline.b),
          isTrue);
      final r = scan(245, 243, 236);
      expect(r.deltaE, lessThan(1.0));
      expect(r.status, ExposureStatus.safe);
    });

    test('Moderately discoloured strip scans as ELEVATED', () {
      final r = scan(228, 220, 200);
      expect(r.status, ExposureStatus.warning,
          reason: 'ΔE ${r.deltaE.toStringAsFixed(2)}');
      expect(r.estimatedPpm, inInclusiveRange(1.0, 10.0));
    });

    test('Dark strip scans as DANGER (≥ 10 ppm)', () {
      final r = scan(35, 30, 25);
      expect(r.status, ExposureStatus.critical);
      expect(r.estimatedPpm, greaterThanOrEqualTo(10.0));
      expect(r.lab.l, lessThan(20.0));
    });

    test('Exposed or dark strip is rejected as a calibration baseline', () {
      final dark = DeltaECalculator.computeBaseline(
          decodeAndSampleFrame(solid(120, 105, 80)).roi);
      expect(ExposureThresholds.isPlausibleBaseline(dark.l, dark.a, dark.b),
          isFalse);
    });

    test('Status tiers use the single 10 ppm limit', () {
      expect(ExposureThresholds.exposureLimitPpm, 10.0);
      expect(ExposureThresholds.estimatePpm(ExposureThresholds.warningMaxDeltaE),
          closeTo(10.0, 1e-9));
      expect(ExposureThresholds.statusFromDeltaE(4.99), ExposureStatus.safe);
      expect(ExposureThresholds.statusFromDeltaE(11.49), ExposureStatus.warning);
      expect(ExposureThresholds.statusFromDeltaE(11.5), ExposureStatus.critical);
      expect(ExposureStatus.critical.ppmRange, '≥ 10 ppm');
    });
  });

  group('2. Ambient Lighting Analysis (BT.601)', () {
    test('Under-exposed dark frame triggers low-light warning', () {
      final darkImage = img.Image(width: 100, height: 100);
      img.fill(darkImage, color: img.ColorRgb8(30, 30, 30));

      final result = LightingAnalyzer.analyze(darkImage);

      expect(result.isTooLow, isTrue);
      expect(result.estimatedLuminance,
          lessThan(ExposureThresholds.minAcceptableLuminance));
      expect(result.brightnessPercent, lessThan(25.0));
    });

    test('Well-lit industrial environment passes lighting gate', () {
      final brightImage = img.Image(width: 100, height: 100);
      img.fill(brightImage, color: img.ColorRgb8(180, 180, 180));

      final result = LightingAnalyzer.analyze(brightImage);

      expect(result.isTooLow, isFalse);
      expect(result.estimatedLuminance,
          greaterThan(ExposureThresholds.minAcceptableLuminance));
      expect(result.brightnessPercent, greaterThan(65.0));
    });
  });

  group('3. Offline Queue Service & SharedPreferences', () {
    late SharedPreferences prefs;
    late OfflineQueueService queueService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      queueService = OfflineQueueService(prefs);
    });

    test('Enqueuing, fetching, and removing offline readings', () async {
      final reading1 = DosimeterReading(
        id: 'offline-001',
        workerId: 'worker-delta',
        deltaE: 7.2,
        estimatedPpm: 5.1,
        status: ExposureStatus.warning,
        labL: 88.0,
        labA: 2.1,
        labB: 9.3,
        createdAt: DateTime.now().toUtc(),
        synced: false,
      );

      final reading2 = DosimeterReading(
        id: 'offline-002',
        workerId: 'worker-delta',
        deltaE: 21.0,
        estimatedPpm: 24.5,
        status: ExposureStatus.critical,
        labL: 60.0,
        labA: 8.4,
        labB: 15.2,
        createdAt: DateTime.now().toUtc(),
        synced: false,
      );

      expect(queueService.queueLength, 0);

      await queueService.enqueue(reading1);
      await queueService.enqueue(reading2);

      expect(queueService.queueLength, 2);

      final queued = queueService.getQueue();
      expect(queued.first.id, 'offline-001');
      expect(queued.last.id, 'offline-002');
      expect(queued.last.status, ExposureStatus.critical);

      await queueService.remove(reading1);
      expect(queueService.queueLength, 1);
      expect(queueService.getQueue().first.id, 'offline-002');

      await queueService.clearAll();
      expect(queueService.queueLength, 0);
    });
  });

  group('3b. Reading history persistence (OPEN-07) and timestamps', () {
    // ignore: deprecated_member_use, invalid_use_of_protected_member
    List<DosimeterReading> items(ReadingsHistoryNotifier n) => n.debugState;
    setUp(() => SharedPreferences.setMockInitialValues({}));

    DosimeterReading reading(String id, {Duration age = Duration.zero}) =>
        DosimeterReading(
          id: id,
          workerId: 'w-persist',
          deltaE: 2,
          estimatedPpm: 0.36,
          status: ExposureStatus.safe,
          labL: 93,
          labA: 0.4,
          labB: 5.5,
          createdAt: DateTime.now().subtract(age),
        );

    test('history survives a restart (new notifier reloads it)', () async {
      final p1 = reading('p-1', age: const Duration(minutes: 2));
      final p2 = reading('p-2');
      final first = ReadingsHistoryNotifier();
      await Future<void>.delayed(Duration.zero); // let it load
      first.add(p1);
      first.add(p2);
      first.updateSyncStatus(p1.copyWith(synced: true));
      await Future<void>.delayed(Duration.zero);

      final second = ReadingsHistoryNotifier();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(items(second).map((r) => r.id), ['p-2', 'p-1']);
      expect(items(second).last.synced, isTrue);
    });

    test('mergeRemote adds cloud readings, marks known ones synced, '
        'drops readings older than 30 days', () async {
      final n = ReadingsHistoryNotifier(persist: false);
      n.add(reading('local-1'));
      n.mergeRemote([
        reading('local-1').copyWith(synced: true),
        reading('remote-1', age: const Duration(hours: 2)).copyWith(synced: true),
        reading('ancient', age: const Duration(days: 40)),
      ]);
      expect(items(n).map((r) => r.id), ['local-1', 'remote-1']);
      expect(items(n).first.synced, isTrue);
    });

    test('created_at is sent as UTC with a zone marker (BUG-027)', () {
      final local = DateTime(2026, 12, 1, 15, 30);
      final json = reading('t').copyWith(createdAt: local).toJson();
      final sent = json['created_at'] as String;
      expect(sent.endsWith('Z'), isTrue);
      expect(DateTime.parse(sent).isAtSameMomentAs(local), isTrue);
      final back = DosimeterReading.fromJson(json);
      expect(back.createdAt.isAtSameMomentAs(local), isTrue);
    });
  });

  group('4. Live Supabase Service Integration', () {
    late SupabaseClient client;
    late SupabaseService service;
    final testWorkerId = 'virt-test-${DateTime.now().millisecondsSinceEpoch}';

    setUpAll(() {
      // TestWidgetsFlutterBinding mocks HTTP by default; enable real HTTP for live DB test
      HttpOverrides.global = null;

      client = SupabaseClient(
        AppStrings.supabaseUrl,
        AppStrings.supabaseAnonKey,
      );
      service = SupabaseService(client);
    });

    test(
        'Live: anonymous sign-in, insert, read back; re-send is ignored; '
        'signed-out client sees nothing',
        () async {
      final reading = DosimeterReading(
        id: const Uuid().v4(),
        workerId: testWorkerId,
        deltaE: 6.4,
        estimatedPpm: 3.5,
        status: ExposureStatus.warning,
        labL: 89.2,
        labA: 1.5,
        labB: 7.8,
        createdAt: DateTime.now(),
      );

      // 1. Insert (signs in anonymously first)
      final inserted = await service.insertReading(reading);
      expect(inserted.synced, isTrue);

      // 2. Read back own readings
      final fetched = await service.fetchOwnReadings();
      final row = fetched.firstWhere((r) => r.id == reading.id);
      expect(row.status, ExposureStatus.warning);
      expect(row.estimatedPpm, closeTo(3.5, 0.01));
      expect(row.createdAt.difference(reading.createdAt).inSeconds.abs(),
          lessThan(2),
          reason: 'timestamps must round-trip without a timezone shift');

      // 3. Re-sending the same id must not overwrite it (insert-only RLS)
      await service.insertReading(reading.copyWith(
          estimatedPpm: 21.0, status: ExposureStatus.critical));
      final again = (await service.fetchOwnReadings())
          .firstWhere((r) => r.id == reading.id);
      expect(again.status, ExposureStatus.warning);

      // 4. Without a session the public key can't read readings at all
      final anonClient =
          SupabaseClient(AppStrings.supabaseUrl, AppStrings.supabaseAnonKey);
      Object? anonError;
      List<dynamic> anonRows = const [];
      try {
        anonRows = await anonClient.from(AppStrings.supabaseTable).select();
      } catch (e) {
        anonError = e;
      }
      expect(anonError != null || anonRows.isEmpty, isTrue);
    });
  },
      // This group writes to the production `dosimeter_logs` table (as a new
      // anonymous user) and needs network access, so it must not run on
      // every `flutter test`. Rows are append-only under RLS: delete test
      // rows from the dashboard if needed.
      skip: Platform.environment['RUN_LIVE_SUPABASE_TESTS'] == '1'
          ? false
          : 'Hits the live Supabase project; set RUN_LIVE_SUPABASE_TESTS=1 to run.');

  group('5. UI Virtual Widget Tests', () {
    // Fresh in-memory prefs per test. Without this the calibration tests only
    // passed when group 3 happened to run first and install the mock; run on
    // their own, `setBaseline` waited on SharedPreferences until the 10-minute
    // test timeout.
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('LOGS renders the latest reading against the 10 ppm limit',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final reading = DosimeterReading(
        id: 'logs-test-1',
        workerId: 'test-worker-99',
        deltaE: 8.0,
        estimatedPpm: 4.2,
        status: ExposureStatus.warning,
        labL: 82.0,
        labA: 4.0,
        labB: 11.0,
        createdAt: DateTime.now(),
        synced: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workerIdProvider.overrideWithValue('1a2b3c4d-0000'),
            readingsHistoryProvider.overrideWith((ref) {
              final notifier = ReadingsHistoryNotifier(persist: false);
              notifier.add(reading);
              return notifier;
            }),
          ],
          child: const MaterialApp(home: GasDetectorGraphScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('4.20'), findsWidgets);
      expect(find.text('ELEVATED / WARN'), findsOneWidget);
      expect(find.text('42% OF LIMIT'), findsWidgets);
      expect(find.text('EXPOSURE LIMIT: 10 PPM'), findsOneWidget);
      expect(find.text('WRK-1A2B'), findsOneWidget);
      // None of the fabricated sensor data is left.
      expect(find.text('SENSOR TEMP'), findsNothing);
      expect(find.text('H2S SENSOR OK'), findsNothing);
      expect(find.text('CEILING: 20.0 PPM'), findsNothing);
    });

    testWidgets(
        'ScanResultScreen renders complete gauge, LAB values, and OSHA notes',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final reading = DosimeterReading(
        id: 'result-test-1',
        workerId: 'worker-alpha',
        deltaE: 22.5,
        estimatedPpm: 27.0,
        status: ExposureStatus.critical,
        labL: 65.4,
        labA: 9.8,
        labB: 18.2,
        createdAt: DateTime.now().toUtc(),
        synced: false,
      );

      final container = ProviderContainer(
        overrides: [
          scanProvider.overrideWith((ref) {
            final notifier = ScanNotifier(ref);
            notifier.state = ScanState(latestResult: reading);
            return notifier;
          }),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ScanResultScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Screen title
      expect(
          find.text(AppStrings.scanResultTitle.toUpperCase()), findsOneWidget);

      // Danger / OSHA Ceiling breach badge
      expect(find.text('DANGER'), findsWidgets);

      // CIELAB section
      expect(find.text('CIELAB SPECTRAL VALUES'), findsOneWidget);
      expect(find.text('65.4'), findsOneWidget);

      // Save & Discard buttons
      expect(find.text(AppStrings.saveReading), findsOneWidget);
      expect(find.text(AppStrings.discardReading), findsOneWidget);
    });

    testWidgets('LOGS peak tile reports a 90 ppm reading as LIMIT REACHED',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      DosimeterReading r(String id, double ppm, ExposureStatus st, int minAgo) =>
          DosimeterReading(
            id: id,
            workerId: 'w-high',
            deltaE: ExposureThresholds.deltaEFromPpm(ppm),
            estimatedPpm: ppm,
            status: st,
            labL: 60,
            labA: 5,
            labB: 12,
            createdAt: DateTime.now().subtract(Duration(minutes: minAgo)),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workerIdProvider.overrideWithValue('w-high'),
            readingsHistoryProvider.overrideWith((ref) {
              final n = ReadingsHistoryNotifier(persist: false);
              n.add(r('r-1', 0.5, ExposureStatus.safe, 120));
              n.add(r('r-2', 90.0, ExposureStatus.critical, 60));
              n.add(r('r-3', 2.0, ExposureStatus.warning, 5));
              return n;
            }),
          ],
          child: const MaterialApp(home: GasDetectorGraphScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PEAK (12H)'), findsOneWidget);
      expect(find.text('90.00'), findsOneWidget);
      expect(find.text('LIMIT REACHED'), findsOneWidget);
      expect(find.text('SCANS (12H)'), findsOneWidget);
    });

    testWidgets(
        'Uncalibrated worker tapping SCAN gets the calibration prompt with BACK and CALIBRATE',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workerIdProvider.overrideWithValue('test-worker-uncalibrated'),
            baselineProvider.overrideWith((ref) => BaselineNotifier()),
          ],
          child: const MaterialApp(home: MainShellScreen(initialIndex: 3)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('NOT CALIBRATED'), findsOneWidget);

      await tester.tap(find.text('SCAN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('CALIBRATION REQUIRED'), findsWidgets);
      expect(find.text('BACK'), findsOneWidget);
      expect(find.text('CALIBRATE'), findsWidgets);

      await tester.tap(find.text('BACK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('BACK'), findsNothing);
      expect(find.text('CONCENTRATION TREND'), findsOneWidget);
    });

    testWidgets('LOGS shows calibration state and follows a reset',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final notifier = BaselineNotifier();
      await notifier.setBaseline(95.0, 0.2, 5.1);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workerIdProvider.overrideWithValue('test-worker-calibrated'),
            baselineProvider.overrideWith((ref) => notifier),
          ],
          child: const MaterialApp(home: GasDetectorGraphScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CALIBRATED'), findsOneWidget);
      expect(find.textContaining('VALID 11H'), findsOneWidget);

      await notifier.resetCalibration();
      await tester.pumpAndSettle();

      expect(find.text('NOT CALIBRATED'), findsOneWidget);
      expect(find.text('NOT CAL'), findsOneWidget);
    });

    testWidgets(
        'ScannerOverlay renders clean reticle without colored corner reference squares',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ScannerOverlay(isCapturing: false),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Alignment prompt exists
      expect(find.text('ALIGN DOSIMETER STRIP WITHIN FRAME'), findsOneWidget);
      expect(find.text('ROI'), findsOneWidget);

      // The 4 corner colored reference squares (W, R, G, B) are completely removed
      expect(find.text('W'), findsNothing);
      expect(find.text('R'), findsNothing);
      expect(find.text('G'), findsNothing);
      expect(find.text('B'), findsNothing);
    });
  });
}
