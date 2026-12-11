import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/sync/supabase_service.dart';
import '../../../models/dosimeter_reading.dart';
import '../../../models/exposure_status.dart';
import '../../../providers/readings_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../../providers/worker_provider.dart';
import '../models/team_member.dart';
import '../../profile/profile_provider.dart';

enum TeamFilter {
  all,
  warning,
  safe,
}

class TeamState {
  const TeamState({
    this.members = const [],
    this.filter = TeamFilter.all,
    this.isLoading = false,
    this.isCloudAvailable = false,
    this.error,
    this.lastUpdated,
  });

  final List<TeamMember> members;
  final TeamFilter filter;
  final bool isLoading;

  /// False when Supabase isn't configured: only this device is listed.
  final bool isCloudAvailable;
  final String? error;
  final DateTime? lastUpdated;

  List<TeamMember> get filteredMembers {
    switch (filter) {
      case TeamFilter.all:
        return members;
      case TeamFilter.warning:
        return members
            .where((m) => m.status != ExposureStatus.safe)
            .toList();
      case TeamFilter.safe:
        return members.where((m) => m.status == ExposureStatus.safe).toList();
    }
  }

  int get safeCount =>
      members.where((m) => m.status == ExposureStatus.safe).length;

  int get warningCount =>
      members.where((m) => m.status != ExposureStatus.safe).length;

  /// Highest reading of anyone in the shift window (0 with no members).
  double get peakPpm =>
      members.fold<double>(0.0, (acc, m) => m.peakPpm > acc ? m.peakPpm : acc);

  TeamState copyWith({
    List<TeamMember>? members,
    TeamFilter? filter,
    bool? isLoading,
    bool? isCloudAvailable,
    String? error,
    bool clearError = false,
    DateTime? lastUpdated,
  }) {
    return TeamState(
      members: members ?? this.members,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      isCloudAvailable: isCloudAvailable ?? this.isCloudAvailable,
      error: clearError ? null : (error ?? this.error),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

final teamProvider = StateNotifierProvider<TeamNotifier, TeamState>((ref) {
  return TeamNotifier(ref, ref.watch(supabaseServiceProvider));
});

/// Builds the team roster from real readings: every worker who uploaded a
/// scan in the last 12 hours (Supabase), plus this device's local readings
/// so you are listed even offline.
///
/// Replaces a hard-coded roster of eight fictional workers whose statuses
/// contradicted the app's own thresholds (OPEN-02), and a "shift dose" that
/// was really an exponential moving average (OPEN-15).
class TeamNotifier extends StateNotifier<TeamState> {
  TeamNotifier(this._ref, this._service)
      : super(TeamState(isCloudAvailable: _service != null)) {
    _rebuild();
    _ref.listen(readingsHistoryProvider, (_, __) => _rebuild());
  }

  final Ref _ref;
  final SupabaseService? _service;
  List<DosimeterReading> _remote = const [];
  Timer? _poll;

  static const Duration pollInterval = Duration(seconds: 60);

  void setFilter(TeamFilter filter) {
    state = state.copyWith(filter: filter);
  }

  /// Polls the cloud while the TEAM tab is visible.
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
      // Names and approved photos may have changed since the last visit.
      _ref.invalidate(directoryProvider);
      state = state.copyWith(
        isLoading: false,
        clearError: true,
        lastUpdated: DateTime.now(),
      );
      _rebuild();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load team readings',
      );
    }
  }

  void _rebuild() {
    final myId = _ref.read(workerIdProvider);
    final cutoff = DateTime.now().subtract(SupabaseService.shiftWindow);
    final byId = <String, DosimeterReading>{
      for (final r in _remote) r.id: r,
      for (final r in _ref.read(readingsHistoryProvider)) r.id: r,
    };
    final byWorker = <String, List<DosimeterReading>>{};
    for (final r in byId.values) {
      if (r.createdAt.isBefore(cutoff)) continue;
      byWorker.putIfAbsent(r.workerId, () => []).add(r);
    }

    final members = byWorker.entries.map((e) {
      final readings = e.value
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final latest = readings.first;
      final peak = readings.fold<double>(
          0.0, (acc, r) => r.estimatedPpm > acc ? r.estimatedPpm : acc);
      return TeamMember(
        workerId: e.key,
        label: workerLabel(e.key),
        isCurrentUser: e.key == myId,
        latestPpm: latest.estimatedPpm,
        peakPpm: peak,
        status: latest.status,
        lastScanAt: latest.createdAt,
        scanCount: readings.length,
      );
    }).toList()
      // You first, then the most at-risk, then most recent.
      ..sort((a, b) {
        if (a.isCurrentUser != b.isCurrentUser) {
          return a.isCurrentUser ? -1 : 1;
        }
        final byStatus = b.status.index.compareTo(a.status.index);
        if (byStatus != 0) return byStatus;
        return b.lastScanAt.compareTo(a.lastScanAt);
      });

    if (mounted) state = state.copyWith(members: members);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
