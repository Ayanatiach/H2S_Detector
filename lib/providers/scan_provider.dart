import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';
import '../core/constants/app_strings.dart';
import '../core/vision/color_extractor.dart';
import '../core/vision/delta_e_calculator.dart';
import '../core/vision/lighting_analyzer.dart';
import '../core/constants/exposure_thresholds.dart';
import '../models/dosimeter_reading.dart';
import '../features/map/providers/facility_map_provider.dart';
import 'worker_provider.dart';

/// State for the scan analysis lifecycle.
class ScanState {
  const ScanState({
    this.isAnalyzing = false,
    this.latestResult,
    this.error,
  });

  final bool isAnalyzing;
  final DosimeterReading? latestResult;
  final String? error;

  ScanState copyWith({
    bool? isAnalyzing,
    DosimeterReading? latestResult,
    String? error,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return ScanState(
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      latestResult: clearResult ? null : (latestResult ?? this.latestResult),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Thrown when the captured frame is too dark for a reliable reading.
class LowLightException implements Exception {
  const LowLightException(this.luminance);

  /// Mean BT.601 luma of the frame (0–255).
  final double luminance;

  @override
  String toString() => AppStrings.lowLightWarning;
}

/// Result of decoding one captured frame.
class FrameSample {
  const FrameSample({required this.roi, required this.lighting});

  /// Mean colour of the central ROI patch.
  final RgbSample roi;

  /// Whole-frame lighting estimate.
  final LightingResult lighting;
}

/// Decode [bytes], sample the central ROI and estimate frame lighting.
///
/// Top-level so it can run on a background isolate via [compute]: decoding a
/// full-resolution camera JPEG in pure Dart takes seconds and froze the UI
/// (including the "processing" spinner) when done on the main isolate.
FrameSample decodeAndSampleFrame(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Failed to decode image data.');
  }
  final roi = ColorExtractor.extractRoi(decoded);
  // Lighting only needs a coarse estimate — analyse a small copy instead of
  // iterating every pixel of a multi-megapixel frame.
  final thumbnail = img.copyResize(decoded, width: 160);
  final lighting = LightingAnalyzer.analyze(thumbnail);
  return FrameSample(roi: roi, lighting: lighting);
}

/// Notifier that drives the dosimeter image analysis pipeline.
class ScanNotifier extends StateNotifier<ScanState> {
  ScanNotifier(this._ref) : super(const ScanState());

  final Ref _ref;
  final _uuid = const Uuid();

  /// Analyse a [XFile] captured from the camera.
  ///
  /// Pipeline:
  ///   1. Decode JPEG bytes into an [img.Image] (background isolate)
  ///   2. Extract average ROI RGB via [ColorExtractor.extractRoi]
  ///   3. Reject frames that are too dark ([LightingAnalyzer])
  ///   4. Run [DeltaECalculator.compute] against the stored baseline
  ///   5. Wrap result into [DosimeterReading] and update state
  ///
  /// On failure [ScanState.latestResult] is null and [ScanState.error] holds
  /// a user-facing message.
  Future<void> analyzeCapture(
    XFile file, {
    double baselineL = ExposureThresholds.baselineL,
    double baselineA = ExposureThresholds.baselineA,
    double baselineB = ExposureThresholds.baselineB,
  }) async {
    // Drop the previous result up front. It used to survive a failed
    // analysis, so the scanner re-showed an old reading as new — or stored
    // it as the calibration baseline.
    state = const ScanState(isAnalyzing: true);

    // Ask for the position now so the GPS fix runs alongside the image
    // analysis instead of after it. Never throws (see currentPosition).
    final fixFuture = _ref.read(locationSourceProvider).currentPosition();

    try {
      // 1. Read JPEG bytes
      final Uint8List bytes = await file.readAsBytes();

      // 2. Decode + sample off the UI isolate
      final frame = await compute(decodeAndSampleFrame, bytes);

      // 3. Lighting gate — a dark frame shifts L* and produces a bogus ΔE
      //    (and a dark calibration would hide real exposure afterwards).
      if (frame.lighting.isTooLow) {
        throw LowLightException(frame.lighting.estimatedLuminance);
      }

      // 4. Compute ΔE against the baseline and map to ppm
      final result = DeltaECalculator.compute(
        frame.roi,
        baselineL: baselineL,
        baselineA: baselineA,
        baselineB: baselineB,
      );

      // 5. Retrieve worker ID
      final workerId = _ref.read(workerIdProvider);

      // 6. Where was this scan taken? Best effort: a missing fix just means
      //    the reading has no map marker, it never fails the scan.
      final fix = await fixFuture;

      // 7. Build the reading model
      final reading = DosimeterReading(
        id: _uuid.v4(),
        workerId: workerId,
        deltaE: result.deltaE,
        estimatedPpm: result.estimatedPpm,
        status: result.status,
        labL: result.lab.l,
        labA: result.lab.a,
        labB: result.lab.b,
        createdAt: DateTime.now(),
        latitude: fix?.latitude,
        longitude: fix?.longitude,
        accuracyM: fix?.accuracy,
      );

      if (!mounted) return;
      state = ScanState(latestResult: reading);
    } catch (e) {
      debugPrint('Scan analysis failed: $e');
      if (!mounted) return;
      state = ScanState(
        error: e is LowLightException
            ? AppStrings.lowLightWarning
            : AppStrings.errorAnalysis,
      );
    }
  }

  void clearResult() {
    state = state.copyWith(clearResult: true, clearError: true);
  }
}

/// Provides the scan notifier scoped to the current session.
final scanProvider = StateNotifierProvider<ScanNotifier, ScanState>((ref) {
  return ScanNotifier(ref);
});
