import 'dart:math';

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/painting.dart';

/// The colour of a [sky] at a point of a page this [width]
Color skyAt(AppSky sky, Offset point, double width) {
  final next = AppSky.stops.indexWhere((stop) => stop > point.dy);
  final gradient = next == -1
      ? sky.colors.last
      : Color.lerp(
          sky.colors[next - 1],
          sky.colors[next],
          (point.dy - AppSky.stops[next - 1]) /
              (AppSky.stops[next] - AppSky.stops[next - 1]),
        )!;

  final center = Offset(sky.glowCenter.x * width, sky.glowCenter.y);
  final distance = (point - center)
      .scale(1 / sky.glowSize.width, 1 / sky.glowSize.height)
      .distance;
  final alpha = sky.glow.a * max<double>(0, 1 - distance);
  return Color.alphaBlend(sky.glow.withValues(alpha: alpha), gradient);
}
