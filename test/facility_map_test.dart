import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import 'package:h2s_sentinel/features/map/providers/facility_map_provider.dart';
import 'package:h2s_sentinel/features/map/widgets/dose_advisory_card.dart';
import 'package:h2s_sentinel/models/dosimeter_reading.dart';
import 'package:h2s_sentinel/models/evacuation_order.dart';
import 'package:h2s_sentinel/models/exposure_status.dart';
import 'package:h2s_sentinel/providers/evacuation_provider.dart';
import 'package:h2s_sentinel/providers/sync_provider.dart';
import 'package:h2s_sentinel/providers/worker_provider.dart';

class FakeLocationSource implements LocationSource {
  FakeLocationSource({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
    this.afterRequest,
    this.fix,
  });

  bool serviceEnabled;
  LocationPermission permission;
  LocationPermission? afterRequest;

  /// What [currentPosition] returns (null = no fix).
  Position? fix;
  int requests = 0;
  final controller = StreamController<Position>.broadcast();

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return afterRequest ?? permission;
  }

  @override
  Stream<Position> positions() => controller.stream;
  @override
  Future<Position?> currentPosition() async => fix;

  void emit(double lat, double lng, double accuracy) {
    controller.add(Position(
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
    ));
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('FacilityMapNotifier — real location only', () {
    test('starts idle: no location request until the map is opened', () {
      final source = FakeLocationSource(permission: LocationPermission.denied);
      final container = ProviderContainer(
          overrides: [locationSourceProvider.overrideWithValue(source)]);
      addTearDown(container.dispose);

      final state = container.read(facilityMapProvider);
      expect(state.status, LocationStatus.idle);
      expect(state.position, isNull);
      expect(source.requests, 0);
    });

    test('follows the real position once tracking starts', () async {
      final source = FakeLocationSource();
      final container = ProviderContainer(
          overrides: [locationSourceProvider.overrideWithValue(source)]);
      addTearDown(container.dispose);

      await container.read(facilityMapProvider.notifier).startTracking();
      expect(container.read(facilityMapProvider).status,
          LocationStatus.searching);

      source.emit(12.97, 77.59, 6.4);
      await _settle();

      final state = container.read(facilityMapProvider);
      expect(state.status, LocationStatus.live);
      expect(state.position, const LatLng(12.97, 77.59));
      expect(state.statusLabel, 'GPS ±6 m');

      container.read(facilityMapProvider.notifier).stopTracking();
      expect(container.read(facilityMapProvider).position, isNotNull,
          reason: 'last known position is kept');
    });

    test('denied permission is reported, not faked', () async {
      final source = FakeLocationSource(
        permission: LocationPermission.denied,
        afterRequest: LocationPermission.denied,
      );
      final container = ProviderContainer(
          overrides: [locationSourceProvider.overrideWithValue(source)]);
      addTearDown(container.dispose);

      await container.read(facilityMapProvider.notifier).startTracking();
      final state = container.read(facilityMapProvider);
      expect(source.requests, 1);
      expect(state.status, LocationStatus.permissionDenied);
      expect(state.position, isNull);
      expect(state.statusLabel, 'LOCATION PERMISSION DENIED');
    });

    test('location services off is reported', () async {
      final source = FakeLocationSource(serviceEnabled: false);
      final container = ProviderContainer(
          overrides: [locationSourceProvider.overrideWithValue(source)]);
      addTearDown(container.dispose);

      await container.read(facilityMapProvider.notifier).startTracking();
      expect(container.read(facilityMapProvider).status,
          LocationStatus.serviceDisabled);
    });
  });

  group('Evacuation orders', () {
    EvacuationOrder order(String id,
            {String by = 'user-a',
            Duration age = Duration.zero,
            bool cleared = false}) =>
        EvacuationOrder(
          id: id,
          issuedBy: by,
          workerId: 'aaaa1111-0000',
          message: 'Evacuate',
          issuedAt: DateTime.now().subtract(age),
          clearedAt: cleared ? DateTime.now() : null,
        );

    test('only uncleared orders from the last 12 h are active', () {
      final state = EvacuationState(
        orders: [
          order('live'),
          order('cleared', cleared: true),
          order('stale', age: const Duration(hours: 13)),
        ],
        currentUserId: 'user-a',
      );
      expect(state.activeOrders.map((o) => o.id), ['live']);
      expect(state.isMine(state.activeOrders.first), isTrue);
      expect(state.isMine(order('x', by: 'user-b')), isFalse);
    });

    test('fromJson parses a Supabase row', () {
      final o = EvacuationOrder.fromJson(const {
        'id': 'e1',
        'issued_by': 'u1',
        'worker_id': 'w1',
        'message': 'Go',
        'latitude': 1.5,
        'longitude': 2,
        'issued_at': '2026-12-01T10:00:00Z',
        'cleared_at': null,
      });
      expect(o.isActive, isTrue);
      expect(o.hasLocation, isTrue);
      expect(o.longitude, 2.0);
    });

    test('broadcast without Supabase fails loudly instead of pretending',
        () async {
      final container = ProviderContainer(overrides: [
        supabaseServiceProvider.overrideWithValue(null),
        workerIdProvider.overrideWithValue('w1'),
      ]);
      addTearDown(container.dispose);

      expect(container.read(evacuationProvider).isAvailable, isFalse);
      final error = await container
          .read(evacuationProvider.notifier)
          .broadcast(message: 'Evacuate');
      expect(error, contains('NOT sent'));
      expect(container.read(evacuationProvider).activeOrders, isEmpty);
    });
  });

  group('Map UI', () {
    testWidgets('DoseAdvisoryCard shows the real latest reading and GPS state',
        (tester) async {
      var backPressed = false;
      final reading = DosimeterReading(
        id: 'r1',
        workerId: 'w1',
        deltaE: 7,
        estimatedPpm: 3.25,
        status: ExposureStatus.warning,
        labL: 80,
        labA: 3,
        labB: 10,
        createdAt: DateTime(2026, 12, 1, 9, 5),
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DoseAdvisoryCard(
            latestReading: reading,
            gpsLabel: 'GPS ±6 m',
            isGpsLive: true,
            onBack: () => backPressed = true,
          ),
        ),
      ));

      expect(find.text('MY EXPOSURE'), findsOneWidget);
      expect(find.text('GPS ±6 m'), findsOneWidget);
      expect(find.text('3.25'), findsOneWidget);
      expect(find.text('LAST SCAN 09:05'), findsOneWidget);
      expect(find.text(ExposureStatus.warning.regulatoryNote), findsOneWidget);
      // Nothing simulated
      expect(find.text('RTK INDUSTRIAL LOCK (±0.4m)'), findsNothing);
      expect(find.text('PPM·H'), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      expect(backPressed, isTrue);
    });

    testWidgets('DoseAdvisoryCard before any scan shows no fake value',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DoseAdvisoryCard(
            latestReading: null,
            gpsLabel: 'ACQUIRING GPS…',
            isGpsLive: false,
            onBack: () {},
          ),
        ),
      ));
      expect(find.text('--'), findsOneWidget);
      expect(find.text('NO SCAN YET'), findsOneWidget);
    });
  });

  test('workerLabel shortens a device UUID', () {
    expect(workerLabel('1a2b3c4d-5e6f-0000-0000-000000000000'), 'WRK-1A2B');
  });
}
