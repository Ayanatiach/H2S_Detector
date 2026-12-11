import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/exposure_thresholds.dart';
import '../../core/theme/kinetic_colors.dart';
import '../../providers/camera_provider.dart';
import '../../providers/scan_provider.dart';
import '../../providers/baseline_provider.dart';
import '../../widgets/calibration_required_dialog.dart';
import 'scanner_overlay.dart';
import 'scan_result_screen.dart';
import '../../l10n/l10n_ext.dart';
import '../../l10n/localize_message.dart';

/// Full-screen camera scanner screen for dosimeter strip reading.
///
/// State machine:
///   1. [_PermissionState] — before / after permission decision
///   2. [_LoadingState]    — CameraController initializing
///   3. [_LiveState]       — live preview + targeting reticle
///   4. [_CapturingState]  — shutter pressed, analysis running
///   5. [_ErrorState]      — generic camera error
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key, this.isCalibrationMode = false});

  /// When true, the captured scan sets the baseline instead of logging a reading.
  final bool isCalibrationMode;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _isCapturing = false;
  late bool _isCalibrationMode;

  /// True while the camera is released because the app went to background.
  bool _releasedForBackground = false;

  // ── Zoom state ───────────────────────────────────────────────────────────
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _baseZoom = 1.0;

  /// Controller the zoom range was read from. Re-read whenever the camera is
  /// re-initialised (e.g. after returning from background), since the new
  /// controller starts at its minimum zoom again.
  CameraController? _zoomController;

  Future<void> _checkAndInitZoom(CameraController controller) async {
    if (identical(_zoomController, controller)) return;
    _zoomController = controller;
    try {
      final minZ = await controller.getMinZoomLevel();
      final maxZ = await controller.getMaxZoomLevel();
      if (mounted && identical(_zoomController, controller)) {
        setState(() {
          _minZoom = minZ;
          _maxZoom = math.max(minZ, math.min(maxZ, 8.0));
          _currentZoom = minZ;
        });
      }
    } catch (_) {}
  }

  Future<void> _setZoomLevel(double zoom) async {
    final camState = ref.read(cameraProvider);
    if (!camState.isReady) return;
    final target = zoom.clamp(_minZoom, _maxZoom);
    setState(() => _currentZoom = target);
    try {
      await camState.controller?.setZoomLevel(target);
    } catch (_) {}
  }

  // ── FAB pulse animation ──────────────────────────────────────────────────
  late final AnimationController _fabPulse;
  late final Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _isCalibrationMode = widget.isCalibrationMode;
    WidgetsBinding.instance.addObserver(this);

    // Lock to portrait for accurate dosimeter framing
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    // FAB subtle pulse when idle
    _fabPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _fabScale = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _fabPulse, curve: Curves.easeInOut),
    );

    // Kick off permission check + camera init on the next frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cameraProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Restore the app-wide portrait lock from main.dart. This used to pass
    // DeviceOrientation.values, which unlocked landscape for the whole app
    // after the first visit to the scanner.
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _fabPulse.dispose();
    // The camera itself is released by the auto-disposing cameraProvider.
    super.dispose();
  }

  /// The camera plugin requires releasing the controller when the app goes
  /// inactive and re-creating it on resume; otherwise the preview freezes or
  /// errors after returning from background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    final camState = ref.read(cameraProvider);
    if (lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.paused) {
      // Only release a running camera — the system permission prompt also
      // makes the app inactive while initialisation is still in progress.
      if (camState.isReady) {
        _releasedForBackground = true;
        ref.read(cameraProvider.notifier).releaseCamera();
      }
    } else if (lifecycle == AppLifecycleState.resumed &&
        _releasedForBackground) {
      _releasedForBackground = false;
      ref.read(cameraProvider.notifier).initialize();
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(localizeMessage(context.l10n, message),
            style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: AppColors.critical,
      ),
    );
  }

  // ── Capture & Analyze ────────────────────────────────────────────────────

  Future<void> _captureAndAnalyze() async {
    final camState = ref.read(cameraProvider);
    if (!camState.isReady || _isCapturing) return;

    // Check if calibration has occurred before capturing an exposure reading
    if (!_isCalibrationMode) {
      // Enforce the 12-hour shift expiry even if the app has stayed open
      // since calibrating (it was only checked at app start).
      await ref.read(baselineProvider.notifier).expireIfStale();
      if (!mounted) return;
      final baseline = ref.read(baselineProvider);
      if (!baseline.isCalibrated) {
        final shouldCalibrate = await showCalibrationRequiredDialog(context);
        if (shouldCalibrate == true && mounted) {
          setState(() => _isCalibrationMode = true);
        }
        return;
      }
    }

    setState(() => _isCapturing = true);
    HapticFeedback.mediumImpact();

    // Read everything from `ref` up front — the widget may be disposed while
    // the capture is in flight.
    final scanNotifier = ref.read(scanProvider.notifier);
    final baselineNotifier = ref.read(baselineProvider.notifier);
    final baseline = ref.read(baselineProvider);
    final isCalibrationCapture = _isCalibrationMode;

    try {
      final controller = camState.controller!;
      final file = await controller.takePicture();

      if (isCalibrationCapture) {
        // ── Calibration path: compare against pure white so we get the
        //    strip's absolute LAB values back.
        await scanNotifier.analyzeCapture(
          file,
          baselineL: 100.0,
          baselineA: 0.0,
          baselineB: 0.0,
        );
      } else {
        // ── Normal scan path: compare against stored baseline
        await scanNotifier.analyzeCapture(
          file,
          baselineL: baseline.l,
          baselineA: baseline.a,
          baselineB: baseline.b,
        );
      }

      if (!mounted) return;
      setState(() => _isCapturing = false);

      final scanState = ref.read(scanProvider);
      final reading = scanState.latestResult;
      if (reading == null) {
        // Analysis failed (e.g. low light). Previously this was silent — and
        // a stale earlier result could be shown or stored instead.
        _showError(scanState.error ?? AppStrings.errorAnalysis);
        return;
      }

      if (isCalibrationCapture) {
        // Reject a strip that is already discoloured: calibrating on it
        // would make later exposure read as SAFE (OPEN-04).
        if (!ExposureThresholds.isPlausibleBaseline(
            reading.labL, reading.labA, reading.labB)) {
          scanNotifier.clearResult();
          if (!mounted) return;
          _showError(AppStrings.baselineRejected);
          return;
        }
        // Persist the scanned strip's own LAB as the new baseline
        await baselineNotifier.setBaseline(
          reading.labL,
          reading.labA,
          reading.labB,
        );
        // A calibration capture is not an exposure reading — don't leave it
        // behind as the "latest result".
        scanNotifier.clearResult();
        if (!mounted) return;
        setState(() => _isCalibrationMode = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.scannerCalibrationComplete(
                reading.labL.toStringAsFixed(1),
                reading.labA.toStringAsFixed(1),
                reading.labB.toStringAsFixed(1),
              ),
              style:
                  GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 12),
            ),
            backgroundColor: KineticColors.emeraldSafe,
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ScanResultScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        _showError(AppStrings.errorAnalysis);
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final camState = ref.watch(cameraProvider);
    final scanState = ref.watch(scanProvider);
    final isAnalyzing = scanState.isAnalyzing;
    final isBusy = _isCapturing || isAnalyzing;

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. Camera preview / state screens ──────────────────────────
          if (camState.isPermissionDenied)
            _PermissionDeniedView(
              isPermanent: camState.error?.contains('permanently') ?? false,
              onRetry: () => ref.read(cameraProvider.notifier).initialize(),
              onOpenSettings: () =>
                  ref.read(cameraProvider.notifier).openSettings(),
            )
          else if (camState.isReady)
            _buildCameraPreview(camState.controller!)
          else if (camState.isInitializing)
            _buildInitializingView()
          else if (camState.error != null)
            _buildErrorView(camState.error!),

          // ── 2. Targeting overlay (only when camera is live) ─────────────
          if (camState.isReady)
            ScannerOverlay(
              isCapturing: isBusy,
              isCalibrationMode: _isCalibrationMode,
            ),

          // ── 3. UI chrome ────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(context),
                if (_isCalibrationMode) _buildCalibrationBanner(),
                const Spacer(),
                if (isAnalyzing) _buildAnalyzingBanner(),
                if (camState.isReady || camState.isInitializing)
                  _buildBottomArea(camState, isBusy),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Camera preview ───────────────────────────────────────────────────────

  Widget _buildCameraPreview(CameraController controller) {
    _checkAndInitZoom(controller);

    final size = MediaQuery.of(context).size;
    // Landscape-oriented preview ratio (e.g. 4:3 → 1.333). In portrait the
    // preview is `width` wide and `width * cameraRatio` tall.
    final cameraRatio = controller.value.aspectRatio;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onScaleStart: (details) {
        _baseZoom = _currentZoom;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount >= 2) {
          final target = (_baseZoom * details.scale).clamp(_minZoom, _maxZoom);
          _setZoomLevel(target);
        }
      },
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.cover,
            // Give the preview its natural aspect ratio and let BoxFit.cover
            // scale it up to fill the screen. Sizing it to the screen ratio
            // instead (as before) forced tight constraints on CameraPreview
            // and stretched the image vertically on modern tall phones.
            child: SizedBox(
              width: size.width,
              height: size.width * cameraRatio,
              child: CameraPreview(controller),
            ),
          ),
        ),
      ),
    );
  }

  // ── Initializing spinner ─────────────────────────────────────────────────

  Widget _buildInitializingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: AppColors.reticle,
              strokeWidth: 2.5,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.scannerInitializing,
            style: GoogleFonts.jetBrainsMono(
              color: AppColors.reticle.withValues(alpha: 0.7),
              fontSize: 11,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  // ── Error view ───────────────────────────────────────────────────────────

  Widget _buildErrorView(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_rounded,
                color: AppColors.critical, size: 64),
            const SizedBox(height: 20),
            Text(
              localizeMessage(context.l10n, error),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => ref.read(cameraProvider.notifier).initialize(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(context.l10n.retry,
                  style: GoogleFonts.jetBrainsMono(letterSpacing: 1.5)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.reticle,
                side: const BorderSide(color: AppColors.reticle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Calibration mode banner ───────────────────────────────────────────────

  Widget _buildCalibrationBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: KineticColors.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KineticColors.amber.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.tune_rounded, color: KineticColors.amber, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.scannerCalibrationBanner,
              style: GoogleFonts.jetBrainsMono(
                color: KineticColors.amber,
                fontSize: 10,
                letterSpacing: 0.8,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            icon: const Icon(Icons.close_rounded,
                color: Colors.white70, size: 16),
            // Hidden when uncalibrated — worker must calibrate, cannot dismiss
            onPressed: ref.read(baselineProvider).isCalibrated
                ? () => setState(() => _isCalibrationMode = false)
                : null,
          ),
        ],
      ),
    );
  }

  // ── Top bar ──────────────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context) {
    final isCalibrated = ref.read(baselineProvider).isCalibrated;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 18),
            ),
          ),

          // ── Mode Indicator / Toggle Pill ──────────────────────────────────
          // When NOT calibrated: shows a locked amber pill — no tap interaction.
          // When calibrated: tappable pill to switch between CALIBRATION and SCAN mode.
          GestureDetector(
            onTap: isCalibrated
                ? () {
                    HapticFeedback.selectionClick();
                    setState(() => _isCalibrationMode = !_isCalibrationMode);
                  }
                : null, // Hard lock — cannot toggle out of calibration
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      _isCalibrationMode ? KineticColors.amber : Colors.white24,
                  width: _isCalibrationMode ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _isCalibrationMode
                          ? KineticColors.amber
                          : KineticColors.emeraldSafe,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isCalibrationMode
                        ? (!isCalibrated
                            ? context.l10n.scannerChipCalibrateFirst // locked label
                            : context.l10n.scannerChipCalibrationMode)
                        : context.l10n.scannerChipOpticalLink,
                    style: GoogleFonts.barlowCondensed(
                      color: _isCalibrationMode
                          ? KineticColors.amber
                          : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  // Lock icon when hard-blocked
                  if (!isCalibrated) ...[
                    const SizedBox(width: 5),
                    const Icon(Icons.lock_rounded,
                        color: KineticColors.amber, size: 11),
                  ],
                ],
              ),
            ),
          ),
          // Spacer to keep the pill centered (same width as back button)
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  // ── Analyzing banner ─────────────────────────────────────────────────────

  Widget _buildAnalyzingBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.reticle.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.reticle,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            context.l10n.scannerProcessing,
            style: GoogleFonts.jetBrainsMono(
              color: AppColors.reticle,
              fontSize: 12,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom area: circular shutter button ─────────────────────────────────

  Widget _buildBottomArea(CameraState camState, bool isBusy) {
    final bool canCapture = camState.isReady && !isBusy;
    final Color ringColor =
        _isCalibrationMode ? KineticColors.amber : KineticColors.blazeOrange;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black87],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Zoom controls ──────────────────────────────────────────────
          if (camState.isReady && _maxZoom > 1.0) _buildZoomBar(),

          // ── Controls Row: Left Satellite (Calibrate) + Center Shutter + Right Satellite (Flash)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Left satellite: Calibrate mode toggle
              // Locked when not yet calibrated — cannot switch to scan mode
              Builder(builder: (context) {
                final isCalibrated = ref.read(baselineProvider).isCalibrated;
                return GestureDetector(
                  onTap: isCalibrated
                      ? () {
                          HapticFeedback.selectionClick();
                          setState(
                              () => _isCalibrationMode = !_isCalibrationMode);
                        }
                      : null, // Hard lock
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isCalibrationMode
                          ? KineticColors.amber.withValues(alpha: 0.25)
                          : Colors.black54,
                      border: Border.all(
                        color: _isCalibrationMode
                            ? KineticColors.amber
                            : Colors.white24,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      isCalibrated ? Icons.tune_rounded : Icons.lock_rounded,
                      color: _isCalibrationMode
                          ? KineticColors.amber
                          : Colors.white54,
                      size: 20,
                    ),
                  ),
                );
              }),
              const SizedBox(width: 24),

              // Center: Circular shutter button
              ScaleTransition(
                scale: isBusy
                    ? const AlwaysStoppedAnimation<double>(1.0)
                    : _fabScale,
                child: GestureDetector(
                  onTap: canCapture ? _captureAndAnalyze : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isBusy
                          ? AppColors.border
                          : ringColor.withValues(alpha: 0.12),
                      border: Border.all(
                        color: isBusy ? AppColors.border : ringColor,
                        width: 3,
                      ),
                      boxShadow: isBusy
                          ? null
                          : [
                              BoxShadow(
                                color: ringColor.withValues(alpha: 0.4),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isBusy ? AppColors.border : ringColor,
                        ),
                        child: isBusy
                            ? const Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white54,
                                  ),
                                ),
                              )
                            : Icon(
                                _isCalibrationMode
                                    ? Icons.tune_rounded
                                    : Icons.camera_alt_rounded,
                                color: Colors.black,
                                size: 26,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Right satellite: Lighting indicator (Flash Toggle)
              Builder(builder: (context) {
                final isFlashOn = camState.controller?.value.flashMode ==
                        FlashMode.torch ||
                    camState.controller?.value.flashMode == FlashMode.always;

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref.read(cameraProvider.notifier).toggleFlash();
                  },
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFlashOn ? Colors.white : Colors.black54,
                      border: Border.all(
                        color: isFlashOn ? Colors.white : Colors.white24,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      isFlashOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: isFlashOn ? Colors.black : Colors.white70,
                      size: 20,
                    ),
                  ),
                );
              }),
            ],
          ),

          const SizedBox(height: 10),

          // Label
          Text(
            isBusy
                ? context.l10n.scannerProcessing
                : (_isCalibrationMode
                    ? context.l10n.scannerCaptureCalibration
                    : context.l10n.scannerCapture),
            style: GoogleFonts.jetBrainsMono(
              color: isBusy ? AppColors.textSecondary : ringColor,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Zoom controls UI ─────────────────────────────────────────────────────

  Widget _buildZoomBar() {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildZoomChip(1.0, '1x'),
          if (_maxZoom >= 2.0) ...[
            const SizedBox(width: 4),
            _buildZoomChip(2.0, '2x'),
          ],
          if (_maxZoom >= 3.0) ...[
            const SizedBox(width: 4),
            _buildZoomChip(3.0, '3x'),
          ],
          if ((_currentZoom - 1.0).abs() > 0.15 &&
              (_currentZoom - 2.0).abs() > 0.15 &&
              (_currentZoom - 3.0).abs() > 0.15) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.reticle.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.reticle.withValues(alpha: 0.6),
                  width: 0.8,
                ),
              ),
              child: Text(
                '${_currentZoom.toStringAsFixed(1)}x',
                style: GoogleFonts.jetBrainsMono(
                  color: AppColors.reticle,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildZoomChip(double level, String label) {
    final isSelected = (_currentZoom - level).abs() < 0.15;
    // Follow the live mode, not the mode the screen was opened with.
    final activeColor =
        _isCalibrationMode ? AppColors.warning : AppColors.reticle;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        _setZoomLevel(level);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            color: isSelected ? Colors.black : Colors.white70,
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Permission denied screen
// ─────────────────────────────────────────────────────────────────────────────

/// Shown when the user has denied (or permanently denied) camera permission.
class _PermissionDeniedView extends StatelessWidget {
  const _PermissionDeniedView({
    required this.isPermanent,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final bool isPermanent;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.criticalBackground,
                border: Border.all(
                    color: AppColors.critical.withValues(alpha: 0.3),
                    width: 1.5),
              ),
              child: const Icon(
                Icons.no_photography_outlined,
                color: AppColors.critical,
                size: 36,
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              context.l10n.scannerCameraAccessRequired,
              textAlign: TextAlign.center,
              style: GoogleFonts.jetBrainsMono(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),

            // Body
            Text(
              isPermanent
                  ? context.l10n.msgCameraPermissionDenied
                  : context.l10n.scannerCameraPermissionBody,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),

            // CTA — open Settings (permanent) or retry prompt (soft deny)
            if (isPermanent)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_rounded, size: 18),
                  label: Text(
                    context.l10n.openSettings,
                    style: GoogleFonts.jetBrainsMono(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  label: Text(
                    context.l10n.grantPermission,
                    style: GoogleFonts.jetBrainsMono(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.reticle,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
