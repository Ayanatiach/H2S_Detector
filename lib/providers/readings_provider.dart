import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_strings.dart';
import '../models/dosimeter_reading.dart';
import '../core/constants/exposure_thresholds.dart';
import '../models/exposure_status.dart';

/// The worker's reading history (most recent first).
///
/// Persisted to SharedPreferences so the LOGS screen, trend chart and shift
/// statistics survive an app restart (OPEN-07). The sync engine also merges
/// in this device's readings fetched back from Supabase.
class ReadingsHistoryNotifier
    extends StateNotifier<List<DosimeterReading>> {
  ReadingsHistoryNotifier({bool persist = true}) : super(const []) {
    if (persist) _load();
  }

  /// Oldest reading kept locally.
  static const Duration retention = Duration(days: 30);

  /// Maximum number of readings kept locally.
  static const int maxReadings = 500;

  SharedPreferences? _prefs;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      final raw = prefs.getStringList(AppStrings.prefReadingHistory) ?? [];
      final stored = <DosimeterReading>[];
      for (final s in raw) {
        try {
          stored.add(DosimeterReading.fromLocalJson(
              jsonDecode(s) as Map<String, dynamic>));
        } catch (_) {
          // Skip a corrupt entry rather than losing the whole history.
        }
      }
      if (!mounted) return;
      // Readings added before the load finished take precedence.
      _setMerged(stored, persist: false);
    } catch (_) {
      // No local storage on this platform: history stays in memory only.
    }
  }

  /// Prepend a new reading to the history.
  ///
  /// Ignores a reading whose id is already present (e.g. a double-tapped
  /// SAVE), which would otherwise skew the shift statistics.
  void add(DosimeterReading reading) {
    if (state.any((r) => r.id == reading.id)) return;
    _setMerged([reading]);
  }

  /// Merge readings fetched from the cloud; known ids are kept as they are
  /// apart from being marked as synced.
  void mergeRemote(List<DosimeterReading> remote) {
    if (remote.isEmpty) return;
    final remoteIds = {for (final r in remote) r.id};
    final local = state
        .map((r) => remoteIds.contains(r.id) && !r.synced
            ? r.copyWith(synced: true)
            : r)
        .toList();
    state = local;
    _setMerged(remote);
  }

  /// Replace an existing reading (e.g. after sync confirms upload).
  void updateSyncStatus(DosimeterReading updated) {
    state = state.map((r) => r.id == updated.id ? updated : r).toList();
    _save();
  }

  /// Clear all readings (e.g. on shift reset).
  void clear() {
    state = const [];
    _save();
  }

  void _setMerged(List<DosimeterReading> incoming, {bool persist = true}) {
    final byId = <String, DosimeterReading>{
      for (final r in incoming) r.id: r,
      for (final r in state) r.id: r, // existing entries win
    };
    final cutoff = DateTime.now().subtract(retention);
    final merged = byId.values
        .where((r) => r.createdAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = merged.length > maxReadings
        ? merged.sublist(0, maxReadings)
        : merged;
    if (persist) _save();
  }

  Future<void> _save() async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setStringList(
        AppStrings.prefReadingHistory,
        state.map((r) => jsonEncode(r.toLocalJson())).toList(),
      );
    } catch (_) {}
  }
}

/// Provides the worker's scan history list.
final readingsHistoryProvider =
    StateNotifierProvider<ReadingsHistoryNotifier, List<DosimeterReading>>(
  (ref) => ReadingsHistoryNotifier(),
);

/// Derived: the single latest reading across the session.
final latestReadingProvider = Provider<DosimeterReading?>((ref) {
  final history = ref.watch(readingsHistoryProvider);
  return history.isEmpty ? null : history.first;
});

// ── Success / Compliance Statistics ───────────────────────────────────────────

/// Aggregated statistics for the current shift's dosimeter readings.
class ReadingStats {
  const ReadingStats({
    required this.total,
    required this.safe,
    required this.warning,
    required this.critical,
    required this.avgPpm,
    required this.peakPpm,
  });

  final int total;
  final int safe;
  final int warning;
  final int critical;

  /// Mean estimated ppm across all readings in this session.
  final double avgPpm;

  /// Peak ppm reading observed this session.
  final double peakPpm;

  /// Percentage of readings that fell within the SAFE tier (< 1 ppm).
  ///
  /// Returns 100.0 when no readings have been taken (optimistic baseline).
  double get successPercent =>
      total == 0 ? 100.0 : (safe / total) * 100.0;

  /// Headroom below the 10 ppm exposure limit for the peak reading, as a
  /// percentage: 100 % = peak at 0 ppm, 0 % = peak at or above the limit.
  double get limitHeadroomPercent =>
      ((1.0 - (peakPpm / ExposureThresholds.exposureLimitPpm)) * 100.0)
          .clamp(0.0, 100.0);

  /// Human label for the overall session health.
  String get sessionHealthLabel {
    if (successPercent >= 90) return 'EXCELLENT';
    if (successPercent >= 70) return 'GOOD';
    if (successPercent >= 50) return 'MARGINAL';
    return 'POOR';
  }

  static const ReadingStats empty = ReadingStats(
    total: 0,
    safe: 0,
    warning: 0,
    critical: 0,
    avgPpm: 0.0,
    peakPpm: 0.0,
  );
}

/// Derived provider that computes [ReadingStats] from the current session history.
final readingSuccessStatsProvider = Provider<ReadingStats>((ref) {
  final history = ref.watch(readingsHistoryProvider);

  if (history.isEmpty) return ReadingStats.empty;

  int safe = 0, warning = 0, critical = 0;
  double sumPpm = 0.0;
  double peakPpm = 0.0;

  for (final r in history) {
    sumPpm += r.estimatedPpm;
    if (r.estimatedPpm > peakPpm) peakPpm = r.estimatedPpm;

    switch (r.status) {
      case ExposureStatus.safe:
        safe++;
      case ExposureStatus.warning:
        warning++;
      case ExposureStatus.critical:
        critical++;
    }
  }

  return ReadingStats(
    total: history.length,
    safe: safe,
    warning: warning,
    critical: critical,
    avgPpm: sumPpm / history.length,
    peakPpm: peakPpm,
  );
});
