import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of any point of what is drawn inside the first [RepaintBoundary].
/// The screen needs a pixel ratio of 1.
Future<Color Function(Offset)> colorsOf(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  final (width, bytes) = (await tester.runAsync(() async {
    final image = await boundary.toImage();
    const format = ui.ImageByteFormat.rawStraightRgba;
    return (image.width, (await image.toByteData(format: format))!);
  }))!;

  Color colorAt(Offset point) {
    final pixel = (point.dy.toInt() * width + point.dx.toInt()) * 4;
    return Color.fromARGB(
      bytes.getUint8(pixel + 3),
      bytes.getUint8(pixel),
      bytes.getUint8(pixel + 1),
      bytes.getUint8(pixel + 2),
    );
  }

  return colorAt;
}

/// The same colour, except for how the graphics engine rounds
Matcher isCloseTo(Color color) => isA<Color>().having(
  (actual) => [
    (actual.r - color.r).abs(),
    (actual.g - color.g).abs(),
    (actual.b - color.b).abs(),
  ],
  'difference from $color',
  everyElement(lessThan(2 / 255)),
);
