import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/arc_geometry.dart';
import 'package:fitadel_design_system/src/components/energy_split.dart';
import 'package:fitadel_design_system/src/components/number_input.dart';
import 'package:fitadel_design_system/src/components/tap_action.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Burned and eaten calories as two half circles on one scale: the gap between
/// their ends is the deficit or the surplus.
///
/// The arcs only repeat what the words around them say, so screen readers skip
/// them.
class const EnergyArcs({
  required final int eaten,

  /// Where the eaten calories come from
  required final EnergySplit split,

  /// Null before this person has set how much they burn
  required final int? burned,

  /// Whether [burned] is the number of a usual day, drawn as a thin line, or
  /// one that was typed for this day
  required final bool isUsualBurn,

  /// In the middle: [ArcsNumber], [ArcsPrompt] or [ArcsField]
  required final Widget child,

  /// What this person burns on a usual day. It sets the scale.
  final int usualBurn = 2000,
  final ({int energy, String label})? goal,

  /// Makes everything one button
  final TapAction? action,
  super.key,
}) extends StatelessWidget {
  static const _maxRadius = 190.0;

  /// Room beside the arcs for their thick ends
  static const _side = 23.0;

  /// Room above and below the arcs
  static const _edge = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final radius = math.min(box.maxWidth / 2 - _side, _maxRadius);
      final innerRadius = radius - 20;
      final arcs = CustomPaint(
        painter: _ArcsPainter(
          radius: radius,
          geometry: ArcGeometry(
            full: ArcGeometry.scaleFor(
              usualBurn: usualBurn.toDouble(),
              eaten: eaten.toDouble(),
              burned: burned?.toDouble(),
              goal: goal?.energy.toDouble(),
            ),
            eaten: eaten.toDouble(),
            burned: burned?.toDouble(),
            goal: goal?.energy.toDouble(),
            radius: innerRadius,
          ),
          split: split,
          isUsualBurn: isUsualBurn,
          goalLabel: goal?.label,
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.3),
          colors: context.colors,
        ),
        child: SizedBox(
          height: radius + 2 * _edge,
          // Letters can't grow further without touching the arcs
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: FittedBox(
              fit: .scaleDown,
              alignment: .bottomCenter,
              child: SizedBox(
                width: 2 * (innerRadius - ArcGeometry.thickness / 2 - 4),
                child: child,
              ),
            ),
          ),
        ),
      );
      final action = this.action;
      if (action == null) return arcs;
      return Semantics(
        button: true,
        label: action.label,
        excludeSemantics: true,
        onTap: action.onTap,
        child: Material(
          type: .transparency,
          child: InkWell(
            onTap: action.onTap,
            borderRadius: .vertical(top: Radius.circular(radius + _edge)),
            child: arcs,
          ),
        ),
      );
    },
  );
}

class const _ArcsPainter({
  required final double radius,
  required final ArcGeometry geometry,
  required final EnergySplit split,
  required final bool isUsualBurn,
  required final String? goalLabel,
  required final TextScaler textScaler,
  required final AppColors colors,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, radius + EnergyArcs._edge);
    Offset at(double angle, double distance) =>
        center - Offset(math.cos(angle), math.sin(angle)) * distance;
    void arc(
      ArcSpan span,
      double radius,
      double width, {
      Color? color,
      Shader? shader,
      StrokeCap cap = .round,
    }) {
      final paint = Paint()
        ..style = .stroke
        ..strokeWidth = width
        ..strokeCap = cap
        ..shader = shader;
      if (color != null) paint.color = color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi + span.from,
        // Nothing at all is drawn for a sweep of 0
        math.max(span.to - span.from, 0.001),
        false,
        paint,
      );
    }

    // Burned
    arc((from: 0, to: math.pi), radius, 1.5, color: colors.track);
    if (geometry.burned case final burned?) {
      final span = (from: 0.0, to: geometry.angle(burned));
      arc(span, radius, 10, color: colors.groove);
      arc(
        span,
        radius,
        isUsualBurn ? 2.5 : 6,
        shader: ui.Gradient.linear(at(0, radius), at(math.pi, radius), [
          colors.burnedStart,
          colors.burnedEnd,
        ]),
      );
    }

    // The deficit as a dotted line, then the empty rest
    final inner = geometry.radius;
    if (geometry.deficit case final deficit?) {
      canvas.drawPoints(
        .points,
        [
          for (var a = deficit.from; a <= deficit.to; a += 7.1 / inner)
            at(a, inner),
        ],
        Paint()
          ..color = colors.balance
          ..strokeWidth = 3
          ..strokeCap = .round,
      );
    }
    if (geometry.rest case final rest?) {
      arc(rest, inner, 1.5, color: colors.track);
    }

    // Eaten. A part that is shorter than it is thick stands upright.
    void part(ArcSpan span, Color color, {double rim = 0}) {
      const thickness = ArcGeometry.thickness;
      final length = (span.to - span.from) * inner;
      if (length >= thickness) {
        const end = thickness / 2;
        arc(
          (from: span.from + end / inner, to: span.to - end / inner),
          inner,
          thickness + 2 * rim,
          color: color,
        );
        return;
      }
      final middle = (span.from + span.to) / 2;
      final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(center: .zero, width: length, height: thickness),
        Radius.circular(length / 2),
      );
      canvas
        ..save()
        ..translate(at(middle, inner).dx, at(middle, inner).dy)
        ..rotate(middle - math.pi / 2)
        ..drawRRect(pill.inflate(rim), Paint()..color = color)
        ..restore();
    }

    var parts = split.parts(colors);
    if (parts.isEmpty) parts = [(share: 1, color: colors.unknownNutrients)];
    final spans = geometry.eaten == 0
        ? const <ArcSpan>[]
        : geometry.eatenParts([for (final part in parts) part.share]);
    for (final span in spans) {
      part(span, colors.rim, rim: 2);
    }
    for (final (index, span) in spans.indexed) {
      part(span, parts[index].color);
      if (geometry.overGoal(span) case final over?) {
        final stripe = 2.5 / inner;
        for (var a = over.from; a + stripe <= over.to; a += 7 / inner) {
          arc(
            (from: a, to: a + stripe),
            inner,
            ArcGeometry.thickness,
            color: colors.stripe,
            cap: .butt,
          );
        }
      }
    }

    // The goal
    if (geometry.goal case final goal?) {
      final angle = geometry.angle(goal);
      canvas.drawLine(
        at(angle, inner - 12),
        at(angle, radius + 9),
        Paint()
          ..color = colors.text
          ..strokeWidth = 1.5
          ..strokeCap = .round,
      );
      _paintGoalLabel(canvas, size, at(angle, radius + 15), angle);
    }
  }

  /// Beside the mark of the goal, or above it near the top. It may reach into
  /// the margins of the page, and breaks into two lines where that is too
  /// little.
  void _paintGoalLabel(Canvas canvas, Size size, Offset anchor, double angle) {
    final side = -math.cos(angle);
    final isRight = side > 0.25;
    final isLeft = side < -0.25;
    final left = isRight ? anchor.dx : 2 - AppSpacing.xl;
    final right = isLeft ? anchor.dx : size.width + AppSpacing.xl - 2;
    final label = TextPainter(
      text: TextSpan(
        text: goalLabel,
        style: AppTextStyles.caption.copyWith(color: colors.textSoft),
      ),
      textAlign: isLeft ? .right : .left,
      textDirection: .ltr,
      textScaler: textScaler,
    )..layout();
    label.layout(maxWidth: math.max(right - left, label.minIntrinsicWidth));
    final Offset corner;
    if (isRight) {
      corner = Offset(
        math.min(left, right - label.width),
        anchor.dy - label.height / 2,
      );
    } else if (isLeft) {
      corner = Offset(right - label.width, anchor.dy - label.height / 2);
    } else {
      corner = anchor - Offset(label.width / 2, label.height - 3);
    }
    label
      ..paint(canvas, corner)
      ..dispose();
  }

  // A rebuild means that a number has changed
  @override
  bool shouldRepaint(_ArcsPainter old) => true;
}

/// The number a day is about, in the middle of the arcs
class const ArcsNumber({
  required final String value,

  /// What the number is: "kcal deficit, 57%"
  required final String label,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, middle) {
      const display = AppTextStyles.display;
      // As big as the arcs allow: they are 242 wide inside on a usual phone
      final scale = middle.maxWidth / 242;
      return Column(
        mainAxisSize: .min,
        children: [
          SizedBox(
            // Beyond this, its upper corners would touch the arcs
            width: 190 * scale,
            child: FittedBox(
              fit: .scaleDown,
              child: Text(
                value,
                textScaler: .noScaling,
                style: display.copyWith(
                  fontSize: display.fontSize! * scale,
                  letterSpacing: display.letterSpacing! * scale,
                ),
              ),
            ),
          ),
          Text(
            label,
            style: AppTextStyles.body.copyWith(color: context.colors.textSoft),
            textAlign: .center,
          ),
        ],
      );
    },
  );
}

/// In the middle of the arcs before there is a number to show
class const ArcsPrompt({
  /// What a tap does: "Add burned calories"
  required final String title,

  /// What for: "to see your deficit"
  required final String text,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    children: [
      Container(
        width: 44,
        height: 44,
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          shape: .circle,
          border: Border.all(color: context.colors.text, width: 1.5),
        ),
        alignment: .center,
        child: const AppIcon(AppIcons.add, size: 26),
      ),
      Text(title, style: AppTextStyles.heading, textAlign: .center),
      Text(
        text,
        style: AppTextStyles.body.copyWith(color: context.colors.textSoft),
        textAlign: .center,
      ),
    ],
  );
}

/// A big number to type in the middle of the arcs. It takes the keyboard as
/// soon as it appears, and typing replaces the number that is there.
class const ArcsField({
  required final String label,

  /// Null while the field is empty
  required final int? value,
  required final ValueChanged<int?> onChanged,

  /// What the number leads to: "1,625 kcal deficit, 61%"
  required final String caption,

  /// The "done" key of the keyboard
  final VoidCallback? onSubmitted,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = UnderlineInputBorder(
      borderSide: BorderSide(color: colors.text, width: 2),
    );
    return Column(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        ExcludeSemantics(child: Text(label, style: AppTextStyles.bodyStrong)),
        SizedBox(
          width: 172,
          child: NumberInput(
            value: value,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            label: label,
            maxDigits: 5,
            autofocus: true,
            style: AppTextStyles.displaySmall,
            textAlign: .center,
            textScaler: .noScaling,
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              contentPadding: .zero,
              enabledBorder: line,
              focusedBorder: line,
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            caption,
            style: AppTextStyles.label.copyWith(color: colors.textSoft),
            textAlign: .center,
          ),
        ),
      ],
    );
  }
}
