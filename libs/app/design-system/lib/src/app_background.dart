import 'dart:ui' as ui;

import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/widgets.dart';

/// The background of a page: the sky of a part of the day, or a single colour
/// for people who prefer it plain.
///
/// Put it around the content that scrolls, so that the sky moves along: cards
/// are easy to read only on its lower, darker part. A page with cards near the
/// top must be [dimmed].
class const AppBackground({
  required final Daytime daytime,
  required final Widget child,
  final bool dimmed = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sky = context.skies?[daytime];
    if (sky == null) return ColoredBox(color: colors.background, child: child);
    return CustomPaint(
      painter: _SkyPainter(sky, veil: dimmed ? colors.veil : null),
      child: child,
    );
  }
}

class const _SkyPainter(final AppSky sky, {final Color? veil})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final page = Offset.zero & size;
    final bottom = AppSky.stops.last;
    final gradient = ui.Gradient.linear(
      Offset.zero,
      Offset(0, bottom),
      sky.colors,
      [for (final stop in AppSky.stops) stop / bottom],
    );
    // A circle of size 1, stretched to the size of the glow
    final glow = ui.Gradient.radial(Offset.zero, 1, [
      sky.glow,
      sky.glow.withValues(alpha: 0),
    ]);
    canvas
      ..save()
      ..clipRect(page)
      ..drawRect(page, Paint()..shader = gradient)
      ..save()
      ..translate(sky.glowCenter.x * size.width, sky.glowCenter.y)
      ..scale(sky.glowSize.width, sky.glowSize.height)
      ..drawCircle(Offset.zero, 1, Paint()..shader = glow)
      ..restore();
    if (veil case final veil?) canvas.drawRect(page, Paint()..color = veil);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.sky != sky || old.veil != veil;
}
