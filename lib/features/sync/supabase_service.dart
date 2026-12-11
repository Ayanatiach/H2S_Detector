import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/dosimeter_reading.dart';
import '../../models/evacuation_order.dart';
import '../../core/constants/app_strings.dart';

/// Service encapsulating all Supabase interactions.
///
/// Every request first makes sure the device has a Supabase Auth session
/// (anonymous sign-in, persisted by supabase_flutter across restarts). Row
/// Level Security ties each row to that session's `auth.uid()`; see
/// `supabase/migrations/` for the schema and policies.
///
/// Table `dosimeter_logs`:
///   id (uuid, pk), user_id (uuid, default auth.uid()), worker_id (text),
///   delta_e, estimated_ppm, status, lab_l, lab_a, lab_b, created_at
///
/// Table `evacuation_orders`:
///   id (uuid, pk), issued_by (uuid, default auth.uid()), worker_id (text),
///   message, latitude, longitude, issued_at, cleared_at
class SupabaseService {
  SupabaseService(this._client);

  final SupabaseClient _client;

  /// For the profile feature (storage and RPCs share this session).
  SupabaseClient get client => _client;

  /// How far back the team view and the evacuation feed look.
  static const Duration shiftWindow = Duration(hours: 12);

  SupabaseQueryBuilder get _readings => _client.from(AppStrings.supabaseTable);
  SupabaseQueryBuilder get _evacuations =>
      _client.from(AppStrings.evacuationTable);

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<void>? _signingIn;

  /// The signed-in user's id, or null before the first successful sign-in.
  String? get userId => _client.auth.currentUser?.id;

  /// Signs in anonymously if there is no session yet. Concurrent callers
  /// share one sign-in request.
  Future<String> ensureSignedIn() async {
    final existing = _client.auth.currentUser;
    if (existing != null) return existing.id;
    _signingIn ??= _client.auth.signInAnonymously().whenComplete(() {
      _signingIn = null;
    });
    await _signingIn;
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Anonymous sign-in returned no user');
    }
    return user.id;
  }

  // ── Readings: write ───────────────────────────────────────────────────────

  /// Uploads [readings]. A reading that is already on the server (same id,
  /// e.g. a retry after a dropped response) is skipped rather than updated:
  /// RLS allows inserts only, so an `upsert` that updates would be refused.
  Future<List<DosimeterReading>> batchInsert(
      List<DosimeterReading> readings) async {
    if (readings.isEmpty) return [];
    await ensureSignedIn();
    final rows = readings.map((r) => r.toJson()).toList();
    await _readings.upsert(rows, onConflict: 'id', ignoreDuplicates: true);
    return readings.map((r) => r.copyWith(synced: true)).toList();
  }

  /// Uploads a single [reading].
  Future<DosimeterReading> insertReading(DosimeterReading reading) async {
    final synced = await batchInsert([reading]);
    return synced.first;
  }

  // ── Readings: read ────────────────────────────────────────────────────────

  /// This device's own readings, newest first.
  Future<List<DosimeterReading>> fetchOwnReadings({int limit = 200}) async {
    final uid = await ensureSignedIn();
    final response = await _readings
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(limit);
    return _parseReadings(response);
  }

  /// Every worker's readings from the current shift window, newest first.
  /// Feeds the TEAM tab. RLS only exposes other workers' rows from the
  /// last 12 hours.
  Future<List<DosimeterReading>> fetchTeamReadings({int limit = 1000}) async {
    await ensureSignedIn();
    final since = DateTime.now().toUtc().subtract(shiftWindow);
    final response = await _readings
        .select()
        .gte('created_at', since.toIso8601String())
        .order('created_at', ascending: false)
        .limit(limit);
    return _parseReadings(response);
  }

  List<DosimeterReading> _parseReadings(List<Map<String, dynamic>> rows) {
    final result = <DosimeterReading>[];
    for (final json in rows) {
      try {
        result.add(DosimeterReading.fromJson(json));
      } catch (_) {
        // Skip malformed rows rather than failing the whole fetch.
      }
    }
    return result;
  }

  // ── Evacuation orders ─────────────────────────────────────────────────────

  /// Broadcasts an evacuation order to every device running the app.
  Future<EvacuationOrder> broadcastEvacuation({
    required String workerId,
    required String message,
    double? latitude,
    double? longitude,
  }) async {
    await ensureSignedIn();
    final row = await _evacuations
        .insert({
          'worker_id': workerId,
          'message': message,
          'latitude': latitude,
          'longitude': longitude,
        })
        .select()
        .single();
    return EvacuationOrder.fromJson(row);
  }

  /// Marks an order as cleared ("all clear"). RLS only lets the device that
  /// issued an order clear it.
  Future<void> clearEvacuation(String orderId) async {
    await ensureSignedIn();
    await _evacuations
        .update({'cleared_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', orderId);
  }

  /// Live feed of recent evacuation orders (Supabase Realtime), newest first.
  Stream<List<EvacuationOrder>> evacuationStream() async* {
    await ensureSignedIn();
    yield* _evacuations
        .stream(primaryKey: ['id'])
        .order('issued_at', ascending: false)
        .limit(20)
        .map((rows) {
      final orders = <EvacuationOrder>[];
      for (final json in rows) {
        try {
          orders.add(EvacuationOrder.fromJson(json));
        } catch (_) {}
      }
      return orders;
    });
  }
}
