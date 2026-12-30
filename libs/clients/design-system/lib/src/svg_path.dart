import 'package:flutter/painting.dart';
import 'package:path_parsing/path_parsing.dart';

/// Turns the `d` of an SVG path into a path to draw
Path readSvgPath(String d) {
  final builder = _PathBuilder();
  writeSvgPathDataToPath(d, builder);
  return builder.path;
}

class _PathBuilder() extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}
