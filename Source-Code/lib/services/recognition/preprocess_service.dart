import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'label_map_service.dart';

/// Decodes, applies EXIF orientation, and aspect-preserving-contains an image
/// into the exact uint8 RGB input expected by [detectorAsset].
///
/// Padding uses neutral grey `128, 128, 128` so no object is cut off by a crop
/// and no invented colour hints are introduced. Returns
/// `detectorInputSize * detectorInputSize * 3` bytes in NHWC order.
Uint8List preprocessForDetector(Uint8List imageBytes) {
  final decoded = img.decodeImage(imageBytes);
  if (decoded == null) {
    throw const FormatException('Could not decode image');
  }
  final oriented = img.bakeOrientation(decoded);
  final size = detectorInputSize;

  final canvas = img.Image(width: size, height: size, numChannels: 3);
  for (final pixel in canvas) {
    pixel
      ..r = 128
      ..g = 128
      ..b = 128;
  }

  final longestSide =
      oriented.width > oriented.height ? oriented.width : oriented.height;
  final scale = size / longestSide;
  final targetWidth = (oriented.width * scale).round().clamp(1, size);
  final targetHeight = (oriented.height * scale).round().clamp(1, size);
  final resized = img.copyResize(
    oriented,
    width: targetWidth,
    height: targetHeight,
  );
  img.compositeImage(
    canvas,
    resized,
    dstX: (size - targetWidth) ~/ 2,
    dstY: (size - targetHeight) ~/ 2,
  );
  return canvas.getBytes(order: img.ChannelOrder.rgb);
}
