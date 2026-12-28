import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compares pictures the way people do. Flutter's own comparator wants every
/// pixel to be equal, but the edges of letters differ a little between macOS
/// and the Linux of CI.
class PictureComparator extends LocalFileComparator {
  new(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final approved = Uint8List.fromList(await getGoldenBytes(golden));
    if (lookTheSame(await decode(imageBytes), await decode(approved))) {
      return true;
    }
    // Flutter's comparison writes the difference to test/failures
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      approved,
    );
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }

  /// Leaves a picture alone while it looks the same, so that updating on
  /// another computer changes only what really changed
  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {
    final file = File.fromUri(basedir.resolveUri(golden));
    if (file.existsSync() &&
        lookTheSame(
          await decode(imageBytes),
          await decode(file.readAsBytesSync()),
        )) {
      return;
    }
    await super.update(golden, imageBytes);
  }
}

/// A picture as four bytes per pixel: red, green, blue, opacity
typedef Pixels = ({int width, int height, Uint8List rgba});

Future<Pixels> decode(Uint8List png) async {
  final image = await decodeImageFromList(png);
  final bytes = await image.toByteData();
  final pixels = (
    width: image.width,
    height: image.height,
    rgba: bytes!.buffer.asUint8List(),
  );
  image.dispose();
  return pixels;
}

/// Compares blocks of 4 x 4 pixels, on a scale from 0 to 255.
///
/// Letters change single pixels, so a block of them differs by up to 10 on
/// average, and never as a whole. One other digit in the smallest text makes it
/// 69, and another colour changes every pixel.
bool lookTheSame(Pixels a, Pixels b) {
  if (a.width != b.width || a.height != b.height) return false;
  for (var top = 0; top < a.height; top += 4) {
    for (var left = 0; left < a.width; left += 4) {
      final differences = [
        for (var y = top; y < min(top + 4, a.height); y++)
          for (var x = left; x < min(left + 4, a.width); x++)
            _difference(a.rgba, b.rgba, (y * a.width + x) * 4),
      ];
      final sum = differences.reduce((a, b) => a + b);
      if (sum > 15 * differences.length || differences.reduce(min) > 2) {
        return false;
      }
    }
  }
  return true;
}

int _difference(Uint8List a, Uint8List b, int pixel) =>
    [for (var i = pixel; i < pixel + 4; i++) (a[i] - b[i]).abs()].reduce(max);
