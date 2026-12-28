import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The one main action of a screen. It looks raised and goes down under the
/// finger. For any other action, take one of Material's buttons.
class const MainButton({
  /// What it does, or null while that isn't possible
  required final VoidCallback? onPressed,
  required final Widget child,

  /// The words for screen readers when [child] is an icon
  final String? label,
  super.key,
}) extends StatelessWidget {
  static const _edge = 4.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Together with an icon of 24 it's as wide as it's high
    final side = label == null ? AppSpacing.xxl : 18.0;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(60, 56 + _edge),
        padding: .fromLTRB(side, 0, side, _edge),
        textStyle: AppTextStyles.button,
        iconSize: 24,
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        overlayColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        backgroundBuilder: (_, states, child) => CustomPaint(
          painter: _RaisedPainter(
            face: states.contains(WidgetState.disabled)
                ? colors.control
                : states.contains(WidgetState.hovered)
                ? Color.lerp(colors.accent, colors.accentEdge, 0.15)!
                : colors.accent,
            edge: states.contains(WidgetState.disabled)
                ? null
                : colors.accentEdge,
            ring: states.contains(WidgetState.focused) ? colors.text : null,
            sunk: states.contains(WidgetState.pressed),
          ),
          child: child,
        ),
        foregroundBuilder: (_, states, child) => Transform.translate(
          offset: Offset(0, states.contains(WidgetState.pressed) ? 3 : 0),
          child: child,
        ),
      ),
      child: label == null ? child : Semantics(label: label, child: child),
    );
  }
}

class const _RaisedPainter({
  required final Color face,
  required final Color? edge,
  required final Color? ring,
  required final bool sunk,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const edgeHeight = MainButton._edge;
    final radius = Radius.circular((size.height - edgeHeight) / 2);
    final top = Rect.fromLTWH(0, 0, size.width, size.height - edgeHeight);
    RRect down(double by) =>
        RRect.fromRectAndRadius(top.shift(Offset(0, by)), radius);
    if (edge case final edge?) {
      canvas.drawRRect(down(edgeHeight), Paint()..color = edge);
    }
    canvas.drawRRect(down(sunk ? 3 : 0), Paint()..color = face);
    if (ring case final ring?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, radius).inflate(3),
        Paint()
          ..color = ring
          ..style = .stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RaisedPainter old) =>
      old.face != face ||
      old.edge != edge ||
      old.ring != ring ||
      old.sunk != sunk;
}
