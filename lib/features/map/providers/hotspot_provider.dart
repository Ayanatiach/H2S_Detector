import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/dosimeter_reading.dart';
import '../../../providers/readings_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../sync/supabase_service.dart';

/// What the map shows as exposure hotspots: every reading from the current
/// shift window that was taken with a GPS fix, from the whole team.
///
/// A hotspot is where a worker *stood* when their dosimeter showed a
/// reading. It is not a measurement of where the gas is.
class HotspotState {
  const HotspotState({
    this.hotspots = const [],
    this.isLoading = false,
    this.isCloudAvailable = false,
    this.error,
    this.lastUpdated,
  });

  /// Readings with a position, newest first.
  final List<DosimeterReading> hotspots;
  final bool isLoading;

  /// False when Supabase isn't configured: only this device's readings.
  final bool isCloudAvailable;
  final String? error;
  final DateTime? lastUpdated;

  /// The highest reading on the map, or null when there are none.
  DosimeterReading? get hottest => hotspots.isEmpty
      ? null
      : hotspots.reduce((a, b) => b.estimatedPpm > a.estimatedPpm ? b : a);

  HotspotState copyWith({
    List<DosimeterReading>? hotspots,
    bool? isLoading,
    String? error,
    bool clearError = false,
    DateTime? lastUpdated,
  }) {
    return HotspotState(
      hotspots: hotspots ?? this.hotspots,
      isLoading: isLoading ?? this.isLoading,
      isCloudAvailable: isCloudAvailable,
      error: clearError ? null : (error ?? this.error),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// How visible a hotspot is for a reading of the given [age]: 1.0 when
/// fresh, fading linearly to [minimum] at the end of the shift window, so a
/// stale reading doesn't look like a current hazard.
double hotspotFreshness(
  Duration age, {
  Duration window = SupabaseService.shiftWindow,
  double minimum = 0.25,
}) {
  if (age <= Duration.zero) return 1.0;
  final t = age.inMilliseconds / window.inMilliseconds;
  return (1.0 - t * (1.0 - minimum)).clamp(minimum, 1.0);
}

final hotspotProvider =
    StateNotifierProvider<HotspotNotifier, HotspotState>((ref) {
  return HotspotNotifier(ref, ref.watch(supabaseServiceProvider));
});

class HotspotNotifier extends StateNotifier<HotspotState> {
  HotspotNotifier(this._ref, this._service)
      : super(HotspotState(isCloudAvailable: _service != null)) {
    _rebuild();
    // This device's own scans appear immediately, without waiting for sync.
    _ref.listen(readingsHistoryProvider, (_, __) => _rebuild());
  }

  final Ref _ref;
  final SupabaseService? _service;
  List<DosimeterReading> _remote = const [];
  Timer? _poll;

  static const Duration pollInterval = Duration(seconds: 30);

  /// Polls the cloud while the map tab is on screen.
  void setVisible(bool visible) {
    _poll?.cancel();
    _poll = null;
    if (!visible || _service == null) return;
    refresh();
    _poll = Timer.periodic(pollInterval, (_) => refresh());
  }

  Future<void> refresh() async {
    final service = _service;
    if (service == null || state.isLoading) return;
    if (!_ref.read(isOnlineProvider)) {
      state = state.copyWith(error: 'Offline — showing your readings only');
      return;
    }
    state = state.copyWith(isLoading: true);
    try {
      final remote = await service.fetchTeamReadings();
      if (!mounted) return;
      _remote = remote;
      state = state.copyWith(
        isLoading: false,
        clearError: true,
        lastUpdated: DateTime.now(),
      );
      _rebuild();
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load team readings',
      );
    }
  }

  void _rebuild() {
    final cutoff = DateTime.now().subtract(SupabaseService.shiftWindow);
    // Local copies win over the cloud's for the same id.
    final byId = <String, DosimeterReading>{
      for (final r in _remote) r.id: r,
      for (final r in _ref.read(readingsHistoryProvider)) r.id: r,
    };
    final hotspots = byId.values
        .where((r) => r.hasLocation && r.createdAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (mounted) state = state.copyWith(hotspots: hotspots);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
