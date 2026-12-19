import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Improves OCR accuracy: fix EXIF rotation, downscale huge photos, grayscale,
/// stretch histogram and boost contrast. Runs in a background isolate.
class ImagePreprocessor {
  /// Returns the path of the processed PNG, or the original path if processing fails.
  static Future<String> prepare(String inputPath) async {
    try {
      final out = '$inputPath.pre.png';
      await compute(_process, [inputPath, out]);
      return out;
    } catch (_) {
      return inputPath;
    }
  }
}

void _process(List<String> args) {
  final bytes = File(args[0]).readAsBytesSync();
  var image = img.decodeImage(bytes);
  if (image == null) throw Exception('Unsupported image');
  image = img.bakeOrientation(image);
  final longest = math.max(image.width, image.height);
  if (longest > 1800) {
    image = img.copyResize(image,
        width: image.width >= image.height ? 1800 : null,
        height: image.height > image.width ? 1800 : null,
        interpolation: img.Interpolation.linear);
  }
  image = img.grayscale(image);
  image = img.normalize(image, min: 0, max: 255);
  image = img.adjustColor(image, contrast: 1.25);
  File(args[1]).writeAsBytesSync(img.encodePng(image));
}
