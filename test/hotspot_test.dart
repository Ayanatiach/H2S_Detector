import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:h2s_sentinel/features/map/providers/facility_map_provider.dart';
import 'package:h2s_sentinel/features/map/providers/hotspot_provider.dart';
import 'package:h2s_sentinel/features/map/views/facility_map.dart';
import 'package:h2s_sentinel/features/map/widgets/hotspot_layer.dart';
import 'package:h2s_sentinel/models/dosimeter_reading.dart';
import 'package:h2s_sentinel/models/exposure_status.dart';
import 'package:h2s_sentinel/providers/readings_provider.dart';
import 'package:h2s_sentinel/providers/scan_provider.dart';
import 'package:h2s_sentinel/providers/sync_provider.dart';
import 'package:h2s_sentinel/providers/worker_provider.dart';

import 'facility_map_test.dart' show FakeLocationSource;

DosimeterReading reading(
  String id, {
  double ppm = 1.0,
  ExposureStatus status = ExposureStatus.warning,
  String worker = 'w-me',
  Duration age = Duration.zero,
  double? lat = 20.0,
  double? lng = 0.0,
  double? accuracy = 10,
}) =>
    DosimeterReading(
      id: id,
      workerId: worker,
      deltaE: 5,
      estimatedPpm: ppm,
      status: status,
      labL: 80,
      labA: 3,
      labB: 10,
      createdAt: DateTime.now().subtract(age),
      latitude: lat,
      longitude: lng,
      accuracyM: accuracy,
    );

Position fixAt(double lat, double lng, double accuracy) => Position(
      latitude: lat,
      longitude: lng,
      accuracy: accuracy,
      timestamp: DateTime.now(),
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

List<Override> baseOverrides({
  FakeLocationSource? source,
  List<DosimeterReading> history = const [],
}) =>
    [
      workerIdProvider.overrideWithValue('w-me'),
      supabaseServiceProvider.overrideWithValue(null),
      locationSourceProvider.overrideWithValue(source ?? FakeLocationSource()),
      readingsHistoryProvider.overrideWith((ref) {
        final n = ReadingsHistoryNotifier(persist: false);
        for (final r in history) {
          n.add(r);
        }
        return n;
      }),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Reading location', () {
    test('toJson carries the position; fromJson reads it back', () {
      final r = reading('a', lat: 12.9716, lng: 77.5946, accuracy: 6.5);
      final json = r.toJson();
      expect(json['latitude'], 12.9716);
      expect(json['longitude'], 77.5946);
      expect(json['accuracy_m'], 6.5);

      final back = DosimeterReading.fromJson(json);
      expect(back.hasLocation, isTrue);
      expect(back.latitude, 12.9716);
      expect(back.accuracyM, 6.5);
    });

    test('a reading without a fix sends nulls and reports no location', () {
      final r = reading('b', lat: null, lng: null, accuracy: null);
      expect(r.hasLocation, isFalse);
      final json = r.toJson();
      // Keys are always present so a batch upload has uniform rows.
      expect(json.containsKey('latitude'), isTrue);
      expect(json['latitude'], isNull);
      expect(json['accuracy_m'], isNull);
    });

    test('a row from before v1.1 (no location columns) still parses', () {
      final back = DosimeterReading.fromJson(const {
        'id': 'old',
        'worker_id': 'w',
        'delta_e': 3,
        'estimated_ppm': 0.5,
        'status': 'safe',
        'created_at': '2026-12-01T10:00:00Z',
      });
      expect(back.hasLocation, isFalse);
      expect(back.accuracyM, isNull);
    });

    test('local storage round-trip keeps the position', () {
      final r = reading('c', lat: 1.5, lng: 2.5, accuracy: 4);
      final back = DosimeterReading.fromLocalJson(r.toLocalJson());
      expect(back.latitude, 1.5);
      expect(back.longitude, 2.5);
      expect(back.accuracyM, 4.0);
    });
  });

  group('hotspotFreshness', () {
    test('1.0 when fresh, fading to the floor at the end of the window', () {
      expect(hotspotFreshness(Duration.zero), 1.0);
      expect(hotspotFreshness(const Duration(hours: 12)), closeTo(0.25, 1e-9));
      expect(hotspotFreshness(const Duration(hours: 6)), closeTo(0.625, 1e-9));
    });

    test('never drops below the floor or rises above 1', () {
      expect(hotspotFreshness(const Duration(hours: 40)), 0.25);
      expect(hotspotFreshness(const Duration(minutes: -5)), 1.0);
    });
  });

  group('HotspotNotifier', () {
    test('keeps only located readings from the last 12 h, newest first', () {
      final container = ProviderContainer(overrides: baseOverrides(history: [
        reading('old-located', age: const Duration(minutes: 90), ppm: 2),
        reading('new-located', age: const Duration(minutes: 5), ppm: 3),
        reading('no-fix', lat: null, lng: null),
        reading('stale', age: const Duration(hours: 13)),
      ]));
      addTearDown(container.dispose);

      final state = container.read(hotspotProvider);
      expect(state.hotspots.map((r) => r.id), ['new-located', 'old-located']);
      expect(state.isCloudAvailable, isFalse);
    });

    test('hottest is the highest ppm, null when there are no hotspots', () {
      final empty = ProviderContainer(overrides: baseOverrides());
      addTearDown(empty.dispose);
      expect(empty.read(hotspotProvider).hottest, isNull);

      final container = ProviderContainer(overrides: baseOverrides(history: [
        reading('a', ppm: 1.2),
        reading('b', ppm: 14.8, status: ExposureStatus.critical),
        reading('c', ppm: 4.0),
      ]));
      addTearDown(container.dispose);
      expect(container.read(hotspotProvider).hottest!.id, 'b');
    });

    test('a scan saved while the map is open appears without a refresh', () {
      final container = ProviderContainer(overrides: baseOverrides());
      addTearDown(container.dispose);
      expect(container.read(hotspotProvider).hotspots, isEmpty);

      container.read(readingsHistoryProvider.notifier).add(reading('live'));
      expect(container.read(hotspotProvider).hotspots.single.id, 'live');
    });
  });

  group('Scan is tagged with where it was taken', () {
    late Directory dir;
    late XFile photo;

    setUpAll(() async {
      dir = await Directory.systemTemp.createTemp('h2s_scan_test');
      // A bright, flat image: passes the low-light gate.
      final image = img.Image(width: 320, height: 240);
      img.fill(image, color: img.ColorRgb8(205, 200, 150));
      final file = File('${dir.path}/strip.jpg')
        ..writeAsBytesSync(img.encodeJpg(image));
      photo = XFile(file.path);
    });

    tearDownAll(() => dir.delete(recursive: true));

    test('a GPS fix lands on the reading', () async {
      final container = ProviderContainer(
        overrides: baseOverrides(
            source: FakeLocationSource(fix: fixAt(12.97, 77.59, 7.5))),
      );
      addTearDown(container.dispose);

      await container.read(scanProvider.notifier).analyzeCapture(photo);
      final result = container.read(scanProvider).latestResult;
      expect(result, isNotNull, reason: container.read(scanProvider).error);
      expect(result!.latitude, 12.97);
      expect(result.longitude, 77.59);
      expect(result.accuracyM, 7.5);
    });

    test('no fix still produces a reading, just without a location', () async {
      final container = ProviderContainer(overrides: baseOverrides());
      addTearDown(container.dispose);

      await container.read(scanProvider.notifier).analyzeCapture(photo);
      final result = container.read(scanProvider).latestResult;
      expect(result, isNotNull, reason: container.read(scanProvider).error);
      expect(result!.hasLocation, isFalse);
    });
  });

  group('Map shows hotspots', () {
    Future<void> pumpMap(WidgetTester tester, List<DosimeterReading> history) =>
        tester.pumpWidget(ProviderScope(
          overrides: baseOverrides(history: history),
          child: const MaterialApp(home: FacilityMapScreen()),
        ));

    testWidgets('a pill per located reading, with the summary legend',
        (tester) async {
      await pumpMap(tester, [
        reading('a', ppm: 2.5, lat: 20.0, lng: 0.0),
        reading('b',
            ppm: 12.3,
            status: ExposureStatus.critical,
            worker: 'w-other',
            lat: 20.01,
            lng: 0.01),
      ]);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HotspotPill), findsNWidgets(2));
      expect(find.text('2.5'), findsOneWidget);
      expect(find.text('12.3'), findsOneWidget);
      expect(find.text('2 READINGS · 12 H · PEAK 12.3 PPM'), findsOneWidget);
      expect(find.textContaining('DANGER'), findsWidgets);
    });

    testWidgets('tapping a pill opens its details, labelled YOU or WRK-',
        (tester) async {
      await pumpMap(tester, [
        reading('mine', ppm: 2.5, lat: 20.0, lng: 0.0),
      ]);
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('2.5'));
      await tester.pumpAndSettle();

      expect(find.text('YOU'), findsOneWidget);
      expect(find.text('ELEVATED'), findsWidgets);
      expect(find.textContaining('not a map of the gas'), findsOneWidget);
    });

    testWidgets(
        'location denied: hotspots stay visible and tappable, the notice '
        'moves into the legend with its action', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: baseOverrides(
          source: FakeLocationSource(
            permission: LocationPermission.denied,
            afterRequest: LocationPermission.denied,
          ),
          history: [reading('mine', ppm: 2.5, lat: 20.0, lng: 0.0)],
        ),
        child: const MaterialApp(home: FacilityMapScreen()),
      ));
      await tester.pump(const Duration(milliseconds: 300));

      // Reachable fix for the user…
      expect(find.text('OPEN SETTINGS'), findsOneWidget);
      // …without a big centred notice sitting over the map.
      expect(find.textContaining('your position can\'t be shown'),
          findsOneWidget);

      await tester.tap(find.text('2.5'));
      await tester.pumpAndSettle();
      expect(find.text('YOU'), findsOneWidget);
    });

    testWidgets('with no located readings it says so, and shows no pills',
        (tester) async {
      await pumpMap(tester, [
        reading('no-fix', lat: null, lng: null),
      ]);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('NO LOCATED READINGS YET'), findsOneWidget);
      expect(find.byType(HotspotPill), findsNothing);
    });
  });
}
