import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/sync/supabase_service.dart';
import '../models/evacuation_order.dart';
import 'sync_provider.dart';
import 'worker_provider.dart';

/// Live evacuation orders shared through Supabase Realtime.
///
/// Replaces a "BROADCAST ORDER" button that only changed local state on the
/// phone that pressed it (OPEN-01). Every running app subscribes to
/// `evacuation_orders`; an active order raises an alarm banner on every tab.
///
/// Limits (shown to the user before broadcasting): it reaches only devices
/// that are running this app and online, and it does not trigger site alarms.
class EvacuationState {
  const EvacuationState({
    this.orders = const [],
    this.isAvailable = false,
    this.isConnected = false,
    this.isBroadcasting = false,
    this.error,
    this.currentUserId,
  });

  /// Recent orders, newest first (active and cleared).
  final List<EvacuationOrder> orders;

  /// False when Supabase isn't configured: broadcasting is impossible.
  final bool isAvailable;

  /// True once the realtime feed has delivered data.
  final bool isConnected;
  final bool isBroadcasting;
  final String? error;
  final String? currentUserId;

  List<EvacuationOrder> get activeOrders {
    final cutoff = DateTime.now().subtract(SupabaseService.shiftWindow);
    return orders
        .where((o) => o.isActive && o.issuedAt.isAfter(cutoff))
        .toList();
  }

  bool isMine(EvacuationOrder order) =>
      currentUserId != null && order.issuedBy == currentUserId;

  EvacuationState copyWith({
    List<EvacuationOrder>? orders,
    bool? isAvailable,
    bool? isConnected,
    bool? isBroadcasting,
    String? error,
    bool clearError = false,
    String? currentUserId,
  }) {
    return EvacuationState(
      orders: orders ?? this.orders,
      isAvailable: isAvailable ?? this.isAvailable,
      isConnected: isConnected ?? this.isConnected,
      isBroadcasting: isBroadcasting ?? this.isBroadcasting,
      error: clearError ? null : (error ?? this.error),
      currentUserId: currentUserId ?? this.currentUserId,
    );
  }
}

class EvacuationNotifier extends StateNotifier<EvacuationState> {
  EvacuationNotifier(this._ref, this._service)
      : super(EvacuationState(isAvailable: _service != null)) {
    if (_service != null) {
      _ref.listen<bool>(isOnlineProvider, (wasOnline, isOnline) {
        if (isOnline && wasOnline != true) _subscribe();
      }, fireImmediately: true);
    }
  }

  final Ref _ref;
  final SupabaseService? _service;
  StreamSubscription<List<EvacuationOrder>>? _sub;
  Timer? _retry;
  final Set<String> _alerted = {};
  bool _firstSnapshot = true;

  void _subscribe() {
    final service = _service;
    if (service == null || !mounted) return;
    _retry?.cancel();
    _sub?.cancel();
    _sub = service.evacuationStream().listen(
      (orders) {
        if (!mounted) return;
        state = state.copyWith(
          orders: orders,
          isConnected: true,
          currentUserId: service.userId,
          clearError: true,
        );
        _alertOnNewOrders();
      },
      onError: (Object e) {
        if (!mounted) return;
        state = state.copyWith(
          isConnected: false,
          error: 'Evacuation feed unavailable: $e',
        );
        _retry = Timer(const Duration(seconds: 15), _subscribe);
      },
    );
  }

  /// Vibrates and plays the system alert for orders this device hasn't seen.
  /// Orders already active when the app starts are shown without the burst.
  void _alertOnNewOrders() {
    var isNew = false;
    for (final o in state.activeOrders) {
      if (_alerted.add(o.id) && !state.isMine(o)) isNew = true;
    }
    if (isNew && !_firstSnapshot) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }
    _firstSnapshot = false;
  }

  /// Broadcasts an evacuation order. Returns null on success, otherwise a
  /// message explaining why it was not sent.
  Future<String?> broadcast({
    required String message,
    double? latitude,
    double? longitude,
  }) async {
    final service = _service;
    if (service == null) {
      return 'Cloud connection not configured — the order was NOT sent.';
    }
    if (!_ref.read(isOnlineProvider)) {
      return 'No network connection — the order was NOT sent. Use your radio or site alarm.';
    }
    state = state.copyWith(isBroadcasting: true, clearError: true);
    try {
      final order = await service.broadcastEvacuation(
        workerId: _ref.read(workerIdProvider),
        message: message,
        latitude: latitude,
        longitude: longitude,
      );
      if (!mounted) return null;
      _alerted.add(order.id);
      // Show it immediately even if the realtime echo is slow.
      final others = state.orders.where((o) => o.id != order.id);
      state = state.copyWith(
        orders: [order, ...others],
        isBroadcasting: false,
        currentUserId: service.userId,
      );
      return null;
    } catch (e) {
      if (mounted) state = state.copyWith(isBroadcasting: false);
      return 'Broadcast failed — the order was NOT sent ($e).';
    }
  }

  /// Issues "all clear" for an order this device issued.
  Future<String?> clear(EvacuationOrder order) async {
    final service = _service;
    if (service == null) return 'Cloud connection not configured.';
    try {
      await service.clearEvacuation(order.id);
      if (!mounted) return null;
      state = state.copyWith(
        orders: state.orders
            .map((o) => o.id == order.id
                ? EvacuationOrder(
                    id: o.id,
                    issuedBy: o.issuedBy,
                    workerId: o.workerId,
                    message: o.message,
                    issuedAt: o.issuedAt,
                    latitude: o.latitude,
                    longitude: o.longitude,
                    clearedAt: DateTime.now(),
                  )
                : o)
            .toList(),
      );
      return null;
    } catch (e) {
      return 'Could not clear the order ($e).';
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}

final evacuationProvider =
    StateNotifierProvider<EvacuationNotifier, EvacuationState>((ref) {
  return EvacuationNotifier(ref, ref.watch(supabaseServiceProvider));
});
