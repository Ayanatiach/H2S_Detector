import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Result from color extraction of a dosimeter ROI patch.
class RgbSample {
  const RgbSample({
    required this.r,
    required this.g,
    required this.b,
    required this.pixelCount,
  });

  /// Mean red channel value (0–255).
  final double r;

  /// Mean green channel value (0–255).
  final double g;

  /// Mean blue channel value (0–255).
  final double b;

  /// Number of pixels sampled (for quality estimation).
  final int pixelCount;

  @override
  String toString() =>
      'RgbSample(r=${r.toStringAsFixed(1)}, g=${g.toStringAsFixed(1)}, b=${b.toStringAsFixed(1)}, n=$pixelCount)';
}

/// Extracts the average RGB colour from the central Region of Interest (ROI)
/// of a captured dosimeter image.
///
/// The ROI is a square centred on the image (the scanner's calibrate point),
/// intended to correspond to the coloured reaction zone of the H₂S dosimeter
/// strip.
abstract final class ColorExtractor {
  /// Side of the sampled square, as a fraction of the image's shorter side.
  ///
  /// A centred square (a) covers the same region whether or not the camera
  /// stored the JPEG rotated via EXIF orientation, and (b) stays inside the
  /// on-screen targeting frame on common phone aspect ratios. The previous
  /// 35 % × 35 % rectangle extended above and below the on-screen frame, so
  /// background around the strip was averaged into the reading.
  static const double roiFraction = 0.2;

  /// Sample the average RGB of the central square ROI of [image].
  ///
  /// Steps:
  ///   1. Compute the pixel coordinates of the centred ROI square.
  ///   2. Iterate over every pixel inside that square.
  ///   3. Accumulate R, G, B channel values and divide by pixel count.
  static RgbSample extractRoi(img.Image image) {
    final w = image.width;
    final h = image.height;
    if (w <= 0 || h <= 0) {
      return const RgbSample(r: 128, g: 128, b: 128, pixelCount: 0);
    }

    // ROI bounds — centred square
    final side = math.max(1, (math.min(w, h) * roiFraction).round());
    final x0 = (w - side) ~/ 2;
    final y0 = (h - side) ~/ 2;
    final x1 = x0 + side;
    final y1 = y0 + side;

    double sumR = 0, sumG = 0, sumB = 0;
    int count = 0;

    for (int y = y0; y < y1; y++) {
      for (int x = x0; x < x1; x++) {
        final pixel = image.getPixel(x, y);
        sumR += pixel.r.toDouble();
        sumG += pixel.g.toDouble();
        sumB += pixel.b.toDouble();
        count++;
      }
    }

    if (count == 0) {
      // Fallback — return neutral grey if image has zero dimensions
      return const RgbSample(r: 128, g: 128, b: 128, pixelCount: 0);
    }

    return RgbSample(
      r: sumR / count,
      g: sumG / count,
      b: sumB / count,
      pixelCount: count,
    );
  }

  /// Extract the average RGB of the entire [image] frame.
  /// Used by [LightingAnalyzer] to estimate ambient luminance.
  static RgbSample extractFull(img.Image image) {
    double sumR = 0, sumG = 0, sumB = 0;
    int count = 0;

    for (final pixel in image) {
      sumR += pixel.r.toDouble();
      sumG += pixel.g.toDouble();
      sumB += pixel.b.toDouble();
      count++;
    }

    if (count == 0) {
      return const RgbSample(r: 128, g: 128, b: 128, pixelCount: 0);
    }

    return RgbSample(
      r: sumR / count,
      g: sumG / count,
      b: sumB / count,
      pixelCount: count,
    );
  }
}
