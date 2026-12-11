import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Only `Supabase` is needed; a full import would also pull in the SDK's many
// re-exports alongside Riverpod's `Provider` types.
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../models/dosimeter_reading.dart';
import '../features/sync/supabase_service.dart';
import '../features/sync/offline_queue_service.dart';
import '../core/constants/app_strings.dart';
import 'readings_provider.dart';

// ── Connectivity ──────────────────────────────────────────────────────────────

/// Stream of current connectivity result.
///
/// Emits the current state first: `onConnectivityChanged` alone does not
/// guarantee an initial event, which left the app treating itself as offline
/// until the network happened to change.
final connectivityProvider =
    StreamProvider<List<ConnectivityResult>>((ref) async* {
  final connectivity = Connectivity();
  try {
    yield await connectivity.checkConnectivity();
  } catch (_) {
    // Plugin unavailable (tests / unsupported platform) — rely on the stream.
  }
  yield* connectivity.onConnectivityChanged;
});

/// True if the device currently has any network access.
final isOnlineProvider = Provider<bool>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.maybeWhen(
    data: (results) => results.isNotEmpty &&
        results.any((r) => r != ConnectivityResult.none),
    orElse: () => false,
  );
});

// ── Supabase ──────────────────────────────────────────────────────────────────

/// The Supabase service, or null when `Supabase.initialize()` failed or never
/// ran (offline-only mode, and widget tests).
final supabaseServiceProvider = Provider<SupabaseService?>((ref) {
  try {
    return SupabaseService(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

// ── Sync State ────────────────────────────────────────────────────────────────

enum SyncStatus { idle, syncing, success, failed, offline }

class SyncState {
  const SyncState({
    this.status = SyncStatus.idle,
    this.queueLength = 0,
    this.message,
  });

  final SyncStatus status;
  final int queueLength;
  final String? message;

  bool get isOffline => status == SyncStatus.offline;
  bool get isSyncing => status == SyncStatus.syncing;

  SyncState copyWith({
    SyncStatus? status,
    int? queueLength,
    String? message,
  }) {
    return SyncState(
      status: status ?? this.status,
      queueLength: queueLength ?? this.queueLength,
      message: message ?? this.message,
    );
  }
}

/// Manages cloud sync, offline queuing, and readings persistence.
class SyncNotifier extends StateNotifier<SyncState> {
  SyncNotifier(this._ref, {SupabaseService? supabase})
      : _supabase = supabase,
        super(const SyncState()) {
    _ready = _init();

    // Flush the queue whenever the device comes (back) online. Fires
    // immediately too, so readings left over from a previous session are
    // uploaded as soon as the app starts with a connection.
    _ref.listen<bool>(
      isOnlineProvider,
      (wasOnline, isOnline) {
        if (isOnline && wasOnline != true) {
          onConnectivityRestored();
        }
      },
      fireImmediately: true,
    );
  }

  final Ref _ref;
  SupabaseService? _supabase;
  OfflineQueueService? _queue;
  late final Future<void> _ready;
  bool _isFlushing = false;

  Future<void> _init() async {
    // Previously nothing ever attached a SupabaseService, so the queue was
    // never uploaded. Connect to the client initialised in main().
    _supabase ??= _ref.read(supabaseServiceProvider);
    try {
      final prefs = await SharedPreferences.getInstance();
      _queue = OfflineQueueService(prefs);
    } catch (_) {
      return; // No local storage available on this platform.
    }
    if (!mounted) return;
    state = state.copyWith(queueLength: _queue!.queueLength);
  }

  void attachSupabase(SupabaseService service) {
    _supabase = service;
  }

  /// Save a reading locally then attempt to sync in the background.
  Future<void> saveAndSync(DosimeterReading reading) async {
    await _ready;
    final queue = _queue;
    if (queue == null) {
      if (mounted) {
        state = state.copyWith(
          status: SyncStatus.failed,
          message: 'Local storage unavailable — reading not queued',
        );
      }
      return;
    }

    await queue.enqueue(reading);
    if (!mounted) return;
    state = state.copyWith(queueLength: queue.queueLength);

    if (_ref.read(isOnlineProvider)) {
      // Upload without making the caller wait on the network.
      unawaited(_flushQueue());
    } else {
      state = state.copyWith(
        status: SyncStatus.offline,
        message: AppStrings.syncStatusOffline,
      );
    }
  }

  /// Attempt to upload all queued readings to Supabase.
  Future<void> _flushQueue() async {
    final queue = _queue;
    if (queue == null || _isFlushing || !mounted) return;

    final pending = queue.getQueue();
    if (pending.isEmpty) {
      await _restoreHistoryOnce();
      return;
    }

    final supabase = _supabase;
    if (supabase == null) {
      // Don't report "Synced" when nothing can reach the cloud.
      state = state.copyWith(
        status: SyncStatus.failed,
        queueLength: pending.length,
        message:
            'Cloud sync not configured — ${pending.length} reading(s) stored locally',
      );
      return;
    }

    _isFlushing = true;
    state = state.copyWith(status: SyncStatus.syncing);

    try {
      final synced = await supabase.batchInsert(pending);
      for (final r in synced) {
        await queue.remove(r);
      }
      if (!mounted) return;

      // Reflect the upload in the session history (synced flag).
      final history = _ref.read(readingsHistoryProvider.notifier);
      for (final r in synced) {
        history.updateSyncStatus(r);
      }

      state = state.copyWith(
        status: SyncStatus.success,
        queueLength: queue.queueLength,
        message: AppStrings.syncStatusOnline,
      );
      _isFlushing = false;
      await _restoreHistoryOnce();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        status: SyncStatus.failed,
        queueLength: queue.queueLength,
        message: '${AppStrings.errorSyncFailed}: $e',
      );
    } finally {
      _isFlushing = false;
    }
  }

  bool _historyRestored = false;

  /// Once per app run, merge this device's readings from Supabase into the
  /// local history (e.g. after a reinstall that kept the auth session, or
  /// readings saved before history was persisted).
  Future<void> _restoreHistoryOnce() async {
    final supabase = _supabase;
    if (_historyRestored || supabase == null || !mounted) return;
    try {
      final remote = await supabase.fetchOwnReadings();
      if (!mounted) return;
      _ref.read(readingsHistoryProvider.notifier).mergeRemote(remote);
      _historyRestored = true;
    } catch (_) {
      // Not critical: retried on the next reconnect.
    }
  }

  /// Called when connectivity is restored — flush the queue.
  Future<void> onConnectivityRestored() async {
    await _ready;
    await _flushQueue();
  }

  int get pendingCount => _queue?.queueLength ?? 0;
}

/// Global sync provider.
final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(ref);
});
