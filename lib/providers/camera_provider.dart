import 'dart:ui' show Offset;

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// State for the camera controller lifecycle.
class CameraState {
  const CameraState({
    this.controller,
    this.isInitializing = false,
    this.isPermissionDenied = false,
    this.error,
  });

  final CameraController? controller;
  final bool isInitializing;

  /// True when the user has permanently denied camera access.
  final bool isPermissionDenied;

  final String? error;

  bool get isReady => controller != null && (controller!.value.isInitialized);

  CameraState copyWith({
    CameraController? controller,
    bool? isInitializing,
    bool? isPermissionDenied,
    String? error,
  }) {
    return CameraState(
      controller: controller ?? this.controller,
      isInitializing: isInitializing ?? this.isInitializing,
      isPermissionDenied: isPermissionDenied ?? this.isPermissionDenied,
      error: error,
    );
  }
}

/// Notifier managing [CameraController] lifecycle.
class CameraNotifier extends StateNotifier<CameraState> {
  CameraNotifier() : super(const CameraState());

  CameraController? _controller;

  /// Incremented by every [initialize] / [releaseCamera] so an initialisation
  /// that is overtaken (screen closed, app backgrounded) can bail out instead
  /// of publishing a controller that has already been released.
  int _session = 0;

  /// Request camera permission then initialize the rear camera at max resolution.
  ///
  /// Call order:
  ///   1. `permission_handler` to check / request [Permission.camera]
  ///   2. On grant → enumerate cameras and open the rear lens
  ///   3. On denial → set [CameraState.isPermissionDenied] = true
  Future<void> initialize() async {
    if (state.isInitializing) return;
    final session = ++_session;
    bool isStale() => !mounted || session != _session;

    // Publish "no controller" before disposing the old one so the preview
    // never renders a disposed controller.
    state = const CameraState(isInitializing: true);

    // Never leak a previous controller: opening the same camera twice fails
    // on many Android devices and keeps the camera (and its privacy
    // indicator) switched on.
    await _disposeController();
    if (isStale()) return;

    try {
      // ── 1. Permission gate ──────────────────────────────────────────────
      final status = await Permission.camera.request();
      if (isStale()) return;
      if (!status.isGranted) {
        state = CameraState(
          isPermissionDenied: true,
          error: status.isPermanentlyDenied
              ? 'Camera access permanently denied. Enable it in Settings > H₂S Detector.'
              : 'Camera permission is required to scan dosimeter strips.',
        );
        return;
      }

      // ── 2. Enumerate cameras ────────────────────────────────────────────
      final cameras = await availableCameras();
      if (isStale()) return;
      if (cameras.isEmpty) {
        state = const CameraState(
          error: 'No camera hardware found on this device.',
        );
        return;
      }

      // Prefer the rear camera
      final rearCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      // ── 3. Open at 720p ───────────────────────────────────────────────
      // The analysis averages a small centre patch, so a 12 MP+ `max`
      // capture only made decoding slow (OPEN-17). 720p still gives a
      // ~144 px patch.
      final controller = CameraController(
        rearCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = controller;

      await controller.initialize();
      if (isStale()) {
        if (identical(_controller, controller)) _controller = null;
        await _safeDispose(controller);
        return;
      }

      // Auto-focus and auto-exposure give the best colorimetric accuracy.
      // Not every device supports these modes; a failure here must not take
      // down an otherwise working camera.
      try {
        await controller.setFocusMode(FocusMode.auto);
      } catch (_) {}
      try {
        await controller.setExposureMode(ExposureMode.auto);
      } catch (_) {}
      // Meter exposure and focus on the centre patch that gets measured,
      // not on whatever background fills the frame (OPEN-05).
      try {
        if (controller.value.exposurePointSupported) {
          await controller.setExposurePoint(const Offset(0.5, 0.5));
        }
      } catch (_) {}
      try {
        if (controller.value.focusPointSupported) {
          await controller.setFocusPoint(const Offset(0.5, 0.5));
        }
      } catch (_) {}
      if (isStale()) return;

      state = CameraState(controller: controller);
    } on CameraException catch (e) {
      if (isStale()) return;
      await _disposeController();
      if (isStale()) return;
      state = CameraState(error: _friendlyError(e));
    } catch (e) {
      if (isStale()) return;
      await _disposeController();
      if (isStale()) return;
      state = CameraState(error: e.toString());
    }
  }

  /// Release the camera resources (e.g. when the app is backgrounded).
  Future<void> releaseCamera() async {
    _session++;
    // Clear the state first so nothing renders the controller while it is
    // being disposed.
    if (mounted) state = const CameraState();
    await _disposeController();
  }

  /// Toggles the flash mode between torch and off.
  Future<void> toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final currentMode = controller.value.flashMode;
      final nextMode =
          currentMode == FlashMode.torch || currentMode == FlashMode.always
              ? FlashMode.off
              : FlashMode.torch;
      await controller.setFlashMode(nextMode);
      // CameraController keeps its own state; re-emit ours so the flash
      // button rebuilds.
      if (mounted) state = state.copyWith();
    } catch (e) {
      // ignore flash error
    }
  }

  /// Open the device's app settings so the user can grant camera permission.
  Future<void> openSettings() => openAppSettings();

  Future<void> _disposeController() async {
    final old = _controller;
    _controller = null;
    if (old != null) await _safeDispose(old);
  }

  static Future<void> _safeDispose(CameraController controller) async {
    try {
      await controller.dispose();
    } catch (_) {}
  }

  String _friendlyError(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
        return 'Camera permission denied. Grant access in device Settings.';
      case 'CameraAccessDeniedWithoutPrompt':
        return 'Camera access permanently denied. Enable it in Settings > H₂S Detector.';
      default:
        return 'Camera error (${e.code}): ${e.description}';
    }
  }

  @override
  void dispose() {
    _session++;
    final controller = _controller;
    _controller = null;
    if (controller != null) _safeDispose(controller);
    super.dispose();
  }
}

/// Camera provider, scoped to the scanner screen.
///
/// Auto-disposed so the camera is released as soon as no screen uses it —
/// previously the controller stayed open (camera indicator on, battery
/// drain) for the rest of the app session after leaving the scanner.
final cameraProvider =
    StateNotifierProvider.autoDispose<CameraNotifier, CameraState>((ref) {
  return CameraNotifier();
});
