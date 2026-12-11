import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../sync/supabase_service.dart';
import 'worker_profile.dart';

enum ClaimFailure { invalid, tooMany, offline, failed }

class ClaimResult {
  const ClaimResult.ok(WorkerProfile this.profile) : failure = null;
  const ClaimResult.failed(ClaimFailure this.failure) : profile = null;

  final WorkerProfile? profile;
  final ClaimFailure? failure;
  bool get isOk => profile != null;
}

/// Thrown when the network is the problem (as opposed to a refusal).
class ProfileOfflineException implements Exception {
  const ProfileOfflineException();
}

/// Everything the profile feature needs from the backend, behind an
/// interface so tests don't need Supabase.
abstract class ProfileService {
  Future<ClaimResult> claim(String code, String deviceId);

  /// The profile this device has claimed, or null if none (e.g. the worker
  /// was deactivated or re-claimed on another phone).
  Future<WorkerProfile?> myProfile();

  /// Uploads [jpeg] and submits it for the supervisor's review.
  Future<WorkerProfile> uploadPhoto(String workerId, Uint8List jpeg);

  Future<Uint8List?> downloadPhoto(String path);

  Future<List<DirectoryEntry>> directory();
}

class SupabaseProfileService implements ProfileService {
  SupabaseProfileService(this._service);

  final SupabaseService _service;

  static const String bucket = 'worker-photos';

  SupabaseClient get _client => _service.client;

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      await _service.ensureSignedIn();
      return await body();
    } on SocketException {
      throw const ProfileOfflineException();
    } on TimeoutException {
      throw const ProfileOfflineException();
    } on AuthRetryableFetchException {
      throw const ProfileOfflineException();
    } on HttpException {
      throw const ProfileOfflineException();
    }
  }

  @override
  Future<ClaimResult> claim(String code, String deviceId) async {
    try {
      final res = await _guard(() => _client.rpc('claim_worker',
          params: {'p_code': code, 'p_device_id': deviceId}));
      final map = Map<String, dynamic>.from(res as Map);
      if (map['ok'] == true) {
        return ClaimResult.ok(WorkerProfile.fromJson(
            Map<String, dynamic>.from(map['profile'] as Map)));
      }
      return ClaimResult.failed(
        map['error'] == 'too_many'
            ? ClaimFailure.tooMany
            : ClaimFailure.invalid,
      );
    } on ProfileOfflineException {
      return const ClaimResult.failed(ClaimFailure.offline);
    } catch (_) {
      return const ClaimResult.failed(ClaimFailure.failed);
    }
  }

  @override
  Future<WorkerProfile?> myProfile() async {
    final res = await _guard(() => _client.rpc('my_profile'));
    if (res == null) return null;
    return WorkerProfile.fromJson(Map<String, dynamic>.from(res as Map));
  }

  @override
  Future<WorkerProfile> uploadPhoto(String workerId, Uint8List jpeg) async {
    final path = '$workerId/${const Uuid().v4()}.jpg';
    return _guard(() async {
      await _client.storage.from(bucket).uploadBinary(
            path,
            jpeg,
            fileOptions: const FileOptions(
                contentType: 'image/jpeg', upsert: false),
          );
      final res =
          await _client.rpc('submit_photo', params: {'p_path': path});
      return WorkerProfile.fromJson(Map<String, dynamic>.from(res as Map));
    });
  }

  @override
  Future<Uint8List?> downloadPhoto(String path) async {
    try {
      return await _guard(() => _client.storage.from(bucket).download(path));
    } on StorageException {
      return null; // not approved (yet) / removed
    }
  }

  @override
  Future<List<DirectoryEntry>> directory() async {
    final rows = await _guard(() => _client
        .from('workers')
        .select('id, employee_id, name, name_hi, approved_photo_path, device_ids'));
    return [
      for (final r in rows) DirectoryEntry.fromJson(Map<String, dynamic>.from(r))
    ];
  }
}
