import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_strings.dart';
import '../../providers/sync_provider.dart';
import '../../providers/worker_provider.dart';
import 'profile_service.dart';
import 'worker_profile.dart';

/// Null when cloud sync isn't configured; the profile screen then explains
/// that linking needs a connection.
final profileServiceProvider = Provider<ProfileService?>((ref) {
  final supabase = ref.watch(supabaseServiceProvider);
  return supabase == null ? null : SupabaseProfileService(supabase);
});

// ── Own profile ─────────────────────────────────────────────────────────────

enum PhotoUploadState { idle, uploading, uploaded, failed }

class ProfileState {
  const ProfileState({
    this.profile,
    this.photo,
    this.upload = PhotoUploadState.idle,
    this.loaded = false,
  });

  /// The worker this device has claimed, or null if not linked.
  final WorkerProfile? profile;

  /// This worker's own photo (processed JPEG), cached on the device so they
  /// always see it, whatever its review status.
  final Uint8List? photo;
  final PhotoUploadState upload;

  /// False until the saved profile has been read from storage.
  final bool loaded;

  bool get isLinked => profile != null;

  ProfileState copyWith({
    WorkerProfile? profile,
    bool clearProfile = false,
    Uint8List? photo,
    bool clearPhoto = false,
    PhotoUploadState? upload,
    bool? loaded,
  }) =>
      ProfileState(
        profile: clearProfile ? null : (profile ?? this.profile),
        photo: clearPhoto ? null : (photo ?? this.photo),
        upload: upload ?? this.upload,
        loaded: loaded ?? this.loaded,
      );
}

final profileProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(
    service: ref.watch(profileServiceProvider),
    deviceId: ref.watch(workerIdProvider),
    onChanged: () => ref.invalidate(directoryProvider),
  );
});

class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier({
    required this.service,
    required this.deviceId,
    this.onChanged,
    this.persist = true,
  }) : super(const ProfileState()) {
    _init();
  }

  final ProfileService? service;
  final String deviceId;
  final void Function()? onChanged;
  final bool persist;

  SharedPreferences? _prefs;

  Future<void> _init() async {
    if (persist) {
      try {
        final prefs = _prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(AppStrings.prefProfile);
        final photo = prefs.getString(AppStrings.prefProfilePhoto);
        if (!mounted) return;
        state = state.copyWith(
          profile: raw == null
              ? null
              : WorkerProfile.fromJson(
                  jsonDecode(raw) as Map<String, dynamic>),
          photo: photo == null ? null : base64Decode(photo),
        );
      } catch (_) {
        // Corrupt or unavailable storage: start unlinked.
      }
    }
    if (mounted) state = state.copyWith(loaded: true);
    unawaited(refresh());
  }

  /// Re-reads the claimed profile from the server (review status, name
  /// changes). Offline or failed: keeps what is cached.
  Future<void> refresh() async {
    final s = service;
    if (s == null || !state.isLinked) return;
    try {
      final fresh = await s.myProfile();
      if (!mounted) return;
      if (fresh == null) {
        // The claim is gone (deactivated, or claimed on another phone).
        await _save(null, null);
        state = state.copyWith(clearProfile: true, clearPhoto: true);
        onChanged?.call();
        return;
      }
      await _save(fresh, state.photo);
      state = state.copyWith(profile: fresh);
    } catch (_) {}
  }

  /// Links this device to a worker using the supervisor's claim code.
  Future<ClaimResult> claim(String code) async {
    final s = service;
    if (s == null) return const ClaimResult.failed(ClaimFailure.offline);
    final result = await s.claim(code, deviceId);
    if (!mounted) return result;
    final profile = result.profile;
    if (profile != null) {
      await _save(profile, state.photo);
      state = state.copyWith(profile: profile);
      onChanged?.call();
    }
    return result;
  }

  /// Stores [jpeg] as this worker's photo: shown to them immediately, then
  /// uploaded for the supervisor's review. Returns false if the upload
  /// failed (the photo stays on this device).
  Future<bool> setPhoto(Uint8List jpeg) async {
    final profile = state.profile;
    final s = service;
    if (profile == null || s == null) return false;
    state = state.copyWith(photo: jpeg, upload: PhotoUploadState.uploading);
    await _save(profile, jpeg);
    try {
      final updated = await s.uploadPhoto(profile.workerId, jpeg);
      if (!mounted) return true;
      await _save(updated, jpeg);
      state = state.copyWith(
          profile: updated, upload: PhotoUploadState.uploaded);
      return true;
    } catch (_) {
      if (mounted) state = state.copyWith(upload: PhotoUploadState.failed);
      return false;
    }
  }

  /// Own photo after a reinstall: pull it back from the server.
  Future<void> restorePhotoIfMissing() async {
    final s = service;
    final path = state.profile?.photoPath;
    if (s == null || path == null || state.photo != null) return;
    try {
      final bytes = await s.downloadPhoto(path);
      if (bytes == null || !mounted) return;
      await _save(state.profile, bytes);
      state = state.copyWith(photo: bytes);
    } catch (_) {}
  }

  Future<void> _save(WorkerProfile? profile, Uint8List? photo) async {
    if (!persist) return;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      if (profile == null) {
        await prefs.remove(AppStrings.prefProfile);
      } else {
        await prefs.setString(
            AppStrings.prefProfile, jsonEncode(profile.toJson()));
      }
      if (photo == null) {
        await prefs.remove(AppStrings.prefProfilePhoto);
      } else {
        await prefs.setString(
            AppStrings.prefProfilePhoto, base64Encode(photo));
      }
    } catch (_) {}
  }
}

// ── Directory (everyone's name and approved photo) ──────────────────────────

/// Names and approved photos of all workers. Cached on the device so names
/// still show when offline; refreshed when the TEAM tab loads.
final directoryProvider = FutureProvider<WorkerDirectory>((ref) async {
  final service = ref.watch(profileServiceProvider);
  final prefs = await SharedPreferences.getInstance().catchError(
      (_) => throw StateError('no storage'));
  WorkerDirectory fromCache() {
    final raw = prefs.getString(AppStrings.prefDirectory);
    if (raw == null) return WorkerDirectory.empty;
    try {
      return WorkerDirectory([
        for (final e in jsonDecode(raw) as List)
          DirectoryEntry.fromJson(Map<String, dynamic>.from(e as Map))
      ]);
    } catch (_) {
      return WorkerDirectory.empty;
    }
  }

  if (service == null) return fromCache();
  try {
    final entries = await service.directory();
    await prefs.setString(AppStrings.prefDirectory,
        jsonEncode([for (final e in entries) e.toJson()]));
    return WorkerDirectory(entries);
  } catch (_) {
    return fromCache();
  }
});

/// A teammate's approved photo (or the own photo's server copy). Cached for
/// the life of the app; null if there is none to show.
final workerPhotoProvider =
    FutureProvider.family<Uint8List?, String>((ref, path) async {
  final service = ref.watch(profileServiceProvider);
  if (service == null) return null;
  try {
    return await service.downloadPhoto(path);
  } catch (_) {
    return null;
  }
});

// ── Names for screens ───────────────────────────────────────────────────────

/// Resolves the id on a reading to a person's name.
class WorkerNames {
  const WorkerNames({
    required this.deviceId,
    required this.profile,
    required this.directory,
  });

  final String deviceId;
  final WorkerProfile? profile;
  final WorkerDirectory directory;

  bool isMe(String id) =>
      id == deviceId ||
      (profile != null &&
          (id == profile!.workerId || profile!.deviceIds.contains(id)));

  /// The supervisor's name for this worker in [languageCode], or null if
  /// they have none (not linked), so callers can fall back to `WRK-XXXX`.
  String? nameOf(String workerId, String languageCode) {
    if (isMe(workerId) && profile != null) {
      return profile!.displayName(languageCode);
    }
    return directory.entryFor(workerId)?.displayName(languageCode);
  }

  String labelOf(String workerId, String languageCode) =>
      nameOf(workerId, languageCode) ?? workerLabel(workerId);
}

final workerNamesProvider = Provider<WorkerNames>((ref) {
  return WorkerNames(
    deviceId: ref.watch(workerIdProvider),
    profile: ref.watch(profileProvider.select((s) => s.profile)),
    directory:
        ref.watch(directoryProvider).valueOrNull ?? WorkerDirectory.empty,
  );
});
