import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Where the device's location fix stands.
enum LocationStatus {
  /// Tracking hasn't been started (the map tab hasn't been opened yet).
  idle,
  searching,
  live,
  serviceDisabled,
  permissionDenied,
  error,
}

extension LocationStatusX on LocationStatus {
  String get label => switch (this) {
        LocationStatus.idle => 'LOCATION OFF',
        LocationStatus.searching => 'ACQUIRING GPS…',
        LocationStatus.live => 'GPS LIVE',
        LocationStatus.serviceDisabled => 'LOCATION SERVICES OFF',
        LocationStatus.permissionDenied => 'LOCATION PERMISSION DENIED',
        LocationStatus.error => 'LOCATION UNAVAILABLE',
      };
}

/// The map tab's state: the device's real position only.
///
/// The previous version simulated a Houston refinery: five hard-coded
/// zones, four fictional co-workers, a movement trail, a jittering dose
/// rate and an "RTK INDUSTRIAL LOCK (±0.4m)" label (OPEN-02). Its location
/// request ran at app start even though the position was never used
/// (OPEN-08).
class FacilityMapState {
  const FacilityMapState({
    this.position,
    this.accuracyMeters,
    this.status = LocationStatus.idle,
  });

  final LatLng? position;
  final double? accuracyMeters;
  final LocationStatus status;

  String get statusLabel => status == LocationStatus.live &&
          accuracyMeters != null
      ? 'GPS ±${accuracyMeters!.toStringAsFixed(0)} m'
      : status.label;

  FacilityMapState copyWith({
    LatLng? position,
    double? accuracyMeters,
    LocationStatus? status,
  }) {
    return FacilityMapState(
      position: position ?? this.position,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      status: status ?? this.status,
    );
  }
}

/// Abstracts Geolocator so the notifier can be tested without the plugin.
abstract class LocationSource {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Stream<Position> positions();

  /// A one-off fix for tagging a scan with where it was taken. Returns null
  /// when there is no usable fix (services off, permission refused, timeout).
  /// Never throws, and never takes longer than a few seconds, so it can't
  /// hold up a scan.
  Future<Position?> currentPosition();
}

class GeolocatorLocationSource implements LocationSource {
  const GeolocatorLocationSource();

  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();
  @override
  Stream<Position> positions() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      );

  /// A fix older than this isn't trusted as "where the scan was taken".
  static const Duration maxFixAge = Duration(minutes: 2);

  @override
  Future<Position?> currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 4),
          ),
        );
      } catch (_) {
        // No fresh fix in time: fall back to a recent cached one.
        final last = await Geolocator.getLastKnownPosition();
        if (last != null &&
            DateTime.now().difference(last.timestamp) <= maxFixAge) {
          return last;
        }
        return null;
      }
    } catch (_) {
      return null;
    }
  }
}

final locationSourceProvider =
    Provider<LocationSource>((ref) => const GeolocatorLocationSource());

class FacilityMapNotifier extends StateNotifier<FacilityMapState> {
  FacilityMapNotifier(this._source) : super(const FacilityMapState());

  final LocationSource _source;
  StreamSubscription<Position>? _sub;

  /// Starts following the device position. Called when the map tab becomes
  /// visible, so the permission prompt appears in context.
  Future<void> startTracking() async {
    if (_sub != null) return;
    state = state.copyWith(status: LocationStatus.searching);
    try {
      if (!await _source.isServiceEnabled()) {
        if (mounted) {
          state = state.copyWith(status: LocationStatus.serviceDisabled);
        }
        return;
      }
      var permission = await _source.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _source.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          state = state.copyWith(status: LocationStatus.permissionDenied);
        }
        return;
      }
      if (!mounted || _sub != null) return;
      _sub = _source.positions().listen(
        (p) {
          if (!mounted) return;
          state = FacilityMapState(
            position: LatLng(p.latitude, p.longitude),
            accuracyMeters: p.accuracy,
            status: LocationStatus.live,
          );
        },
        onError: (Object _) {
          if (mounted) state = state.copyWith(status: LocationStatus.error);
          _sub?.cancel();
          _sub = null;
        },
      );
    } catch (_) {
      if (mounted) state = state.copyWith(status: LocationStatus.error);
    }
  }

  /// Stops GPS updates (map tab hidden) to save battery. The last known
  /// position is kept.
  void stopTracking() {
    _sub?.cancel();
    _sub = null;
    if (state.status == LocationStatus.live ||
        state.status == LocationStatus.searching) {
      state = state.copyWith(status: LocationStatus.idle);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final facilityMapProvider =
    StateNotifierProvider<FacilityMapNotifier, FacilityMapState>((ref) {
  return FacilityMapNotifier(ref.watch(locationSourceProvider));
});
