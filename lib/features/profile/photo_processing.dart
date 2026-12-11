import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

/// Side length of the stored profile photo.
const int profilePhotoSize = 256;

/// Turns whatever the camera or gallery gave us into a small square JPEG:
/// rotated upright, centre-cropped, 256 px, ~10-25 KB. Runs off the UI
/// thread. Returns null if the bytes aren't a readable image.
Future<Uint8List?> processProfilePhoto(Uint8List raw) =>
    compute(_process, raw);

Uint8List? _process(Uint8List raw) {
  try {
    return _crop(raw);
  } catch (_) {
    // Truncated or malformed files make the decoder throw.
    return null;
  }
}

Uint8List? _crop(Uint8List raw) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) return null;
  final upright = img.bakeOrientation(decoded);
  final side =
      upright.width < upright.height ? upright.width : upright.height;
  final square = img.copyCrop(
    upright,
    x: (upright.width - side) ~/ 2,
    y: (upright.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final small = side > profilePhotoSize
      ? img.copyResize(square,
          width: profilePhotoSize,
          height: profilePhotoSize,
          interpolation: img.Interpolation.average)
      : square;
  return Uint8List.fromList(img.encodeJpg(small, quality: 82));
}
