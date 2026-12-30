import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/logo.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:fitadel_design_system/src/svg_path.dart';
import 'package:flutter/widgets.dart';

/// Fitadel's logo in the colours of the theme. Screen readers skip it, so the
/// name belongs next to it.
class const AppLogo({required final double width, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width / Logo.size.aspectRatio),
    painter: _LogoPainter(context.colors),
  );
}

class const _LogoPainter(final AppColors colors) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / Logo.size.width);
    for (final (color, line) in Logo.lines(colors)) {
      canvas.drawPath(
        readSvgPath(line),
        Paint()
          ..color = color
          ..style = .stroke
          ..strokeWidth = Logo.lineWidth
          ..strokeCap = .round,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.colors != colors;
}
