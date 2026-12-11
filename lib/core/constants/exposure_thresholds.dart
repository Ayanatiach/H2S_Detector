import 'dart:math' as math;

import '../../models/exposure_status.dart';

/// Thresholds and calibration constants for the H₂S dosimeter CIELAB engine.
///
/// Governing limit: **10 ppm** — NIOSH REL ceiling and the OSHA construction /
/// shipyard PEL. It is more protective than the OSHA general-industry
/// 20 ppm ceiling, and it is the single limit used everywhere in the app
/// (status tiers, result screen, LOGS, team view).
///
/// Status tiers (by estimated ppm):
///   • SAFE      < 1 ppm   (ACGIH TLV-TWA is 1 ppm)
///   • ELEVATED  1 – 10 ppm
///   • DANGER    ≥ 10 ppm
abstract final class ExposureThresholds {
  // ── Exposure limit ───────────────────────────────────────────────────────

  /// The exposure limit (ppm) the whole app reports against.
  static const double exposureLimitPpm = 10.0;

  /// Estimated ppm at which a reading stops being SAFE.
  static const double elevatedFromPpm = 1.0;

  // ── ΔE Thresholds (CIE76 Euclidean distance) ─────────────────────────────

  /// ΔE below this value → SAFE (< 1 ppm).
  static const double safeMaxDeltaE = 5.0;

  /// ΔE at or above this value → DANGER (≥ [exposureLimitPpm]).
  ///
  /// Derived from the calibration curve: 10 ppm ↔ ΔE 11.5. (Was 18.0 ↔
  /// 20 ppm while other screens used 10 ppm — see OPEN-06.)
  static const double warningMaxDeltaE = 11.5;

  /// Knee of the placeholder ΔE → ppm curve (ΔE 18 ↔ 20 ppm). Only used by
  /// [estimatePpm]; it is not a status threshold.
  static const double curveKneeDeltaE = 18.0;

  // ── Baseline validation ──────────────────────────────────────────────────

  /// Maximum ΔE between a calibration sample and the factory substrate
  /// ([baselineL], [baselineA], [baselineB]). A larger distance means the
  /// strip is probably already exposed (or badly lit) and is rejected as a
  /// baseline. Provisional — tune with real unexposed strips.
  static const double maxBaselineDeviationDeltaE = 20.0;

  // ── Baseline CIELAB (unexposed dosimeter substrate) ───────────────────────
  /// Default baseline L* — near-white / pale cream substrate
  static const double baselineL = 95.0;

  /// Default baseline a* — very slight red-green balance
  static const double baselineA = 0.0;

  /// Default baseline b* — slight warm yellow tint of unloaded paper
  static const double baselineB = 5.0;

  // ── Lighting ──────────────────────────────────────────────────────────────
  /// Luminance threshold below which we show a low-light warning.
  /// Expressed as a 0–255 mean channel value of the full frame.
  static const double minAcceptableLuminance = 60.0;

  // ── Chart ─────────────────────────────────────────────────────────────────
  /// Maximum Y-axis value for the exposure chart.
  static const double chartMaxDeltaE = 30.0;

  // ── Calibration Curve: ΔE → estimated ppm ────────────────────────────────
  /// Linear calibration mapping from CIE76 ΔE to cumulative estimated H₂S exposure (ppm).
  ///
  /// Response zones:
  ///   • 0 ≤ ΔE < 5.0  → 0.0 to 0.9 ppm (Safe baseline)
  ///   • 5.0 ≤ ΔE < 18.0 → 1.0 to 19.0 ppm (10 ppm is reached at ΔE 11.5)
  ///   • ΔE ≥ 18.0     → 20.0+ ppm
  ///     Continues linearly with a constant slope of 2.5 ppm per ΔE unit:
  ///     ΔE = 18.0 → 20 ppm
  ///     ΔE = 30.0 → 50 ppm
  ///     ΔE = 46.0 → 90 ppm
  ///     ΔE = 50.0 → 100 ppm
  static double estimatePpm(double deltaE) {
    if (deltaE <= 0.0) return 0.0;
    if (deltaE < safeMaxDeltaE) {
      // Linear 0→0.9 ppm over ΔE 0→5
      return (deltaE / safeMaxDeltaE) * 0.9;
    } else if (deltaE < curveKneeDeltaE) {
      // Linear 1→19 ppm over ΔE 5→18
      final t = (deltaE - safeMaxDeltaE) / (curveKneeDeltaE - safeMaxDeltaE);
      return 1.0 + t * 18.0;
    } else {
      // Continuous linear response without ceiling clamping:
      // Slope: (50 - 20) / (30 - 18) = 2.5 ppm / ΔE
      return 20.0 + (deltaE - curveKneeDeltaE) * 2.5;
    }
  }

  /// Inverse calibration mapping: estimated ppm → ΔE.
  static double deltaEFromPpm(double ppm) {
    if (ppm <= 0.0) return 0.0;
    if (ppm < 0.9) {
      return (ppm / 0.9) * safeMaxDeltaE;
    } else if (ppm < 1.0) {
      // The forward curve jumps from 0.9 to 1.0 ppm at ΔE = 5.0, so nothing
      // maps into this gap. Snap to the boundary — the warning formula below
      // returned ΔE < 5 here, making the inverse non-monotonic.
      return safeMaxDeltaE;
    } else if (ppm < 20.0) {
      final t = (ppm - 1.0) / 18.0;
      return safeMaxDeltaE + t * (curveKneeDeltaE - safeMaxDeltaE);
    } else {
      return curveKneeDeltaE + (ppm - 20.0) / 2.5;
    }
  }

  /// Calculates dynamic maximum Y-axis value for charts ensuring headroom and clean tick steps.
  static double computeChartMax(double maxObserved, {double baselineMax = 30.0}) {
    if (maxObserved <= baselineMax * 0.85) {
      return baselineMax;
    }
    // Add ~15% headroom and round up to a clean step
    final rawTarget = maxObserved * 1.15;
    final step = rawTarget > 120.0 ? 25.0 : (rawTarget > 60.0 ? 20.0 : 10.0);
    return (rawTarget / step).ceil() * step;
  }

  /// ΔE76 between a calibration sample and the factory substrate.
  static double baselineDeviation(double l, double a, double b) {
    final dl = l - baselineL, da = a - baselineA, db = b - baselineB;
    return math.sqrt(dl * dl + da * da + db * db);
  }

  /// Whether a calibration sample looks like an unexposed strip (OPEN-04).
  static bool isPlausibleBaseline(double l, double a, double b) =>
      baselineDeviation(l, a, b) <= maxBaselineDeviationDeltaE;

  /// Determine [ExposureStatus] from a raw ΔE value.
  static ExposureStatus statusFromDeltaE(double deltaE) {
    if (deltaE < safeMaxDeltaE) return ExposureStatus.safe;
    if (deltaE < warningMaxDeltaE) return ExposureStatus.warning;
    return ExposureStatus.critical;
  }
}
