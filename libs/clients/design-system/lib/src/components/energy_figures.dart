import 'dart:math' as math;

import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/tap_action.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The key numbers below the arcs, next to each other
class const EnergyFigures(final List<EnergyFigure> figures, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => context.hasLargeText
      ? Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: figures,
        )
      : Row(
          // The numbers stay on one line when a label needs two
          crossAxisAlignment: .end,
          spacing: AppSpacing.sm,
          children: [for (final figure in figures) Expanded(child: figure)],
        );
}

/// Shows which part of the arcs a figure belongs to
enum FigureMark { eaten, overGoal, usualBurn, burned }

/// One of the [EnergyFigures]: eaten, left to eat, burned
class const EnergyFigure({
  required final String label,

  /// The number, or what a tap does while there is none
  required final String value,
  final FigureMark? mark,

  /// Makes it a button
  final TapAction? action,

  /// Behind the value of a button: a pencil, or an arrow to another page
  final AppIcons actionIcon = AppIcons.edit,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final action = this.action;
    final isOver = mark == .overGoal;
    final words = Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        if (mark case final mark?)
          CustomPaint(
            size: Size(isOver ? 18 : 10, 10),
            painter: _MarkPainter(mark, colors),
          ),
        Flexible(
          child: Text(
            label,
            style: isOver
                ? AppTextStyles.labelStrong
                : AppTextStyles.label.copyWith(color: colors.textSoft),
          ),
        ),
      ],
    );
    final number = FittedBox(
      fit: .scaleDown,
      child: Row(
        spacing: 6,
        children: [
          Text(value, style: AppTextStyles.figure),
          if (action != null)
            IconTheme.merge(
              data: IconThemeData(color: colors.textSoft, size: 16),
              child: AppIcon(actionIcon),
            ),
        ],
      ),
    );
    final figure = context.hasLargeText
        ? Row(
            mainAxisAlignment: .spaceBetween,
            spacing: AppSpacing.md,
            children: [
              Flexible(child: words),
              number,
            ],
          )
        : Column(mainAxisSize: .min, spacing: 2, children: [words, number]);
    if (action == null) return MergeSemantics(child: figure);
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      onTap: action.onTap,
      child: Material(
        type: .transparency,
        child: InkWell(
          onTap: action.onTap,
          borderRadius: .circular(AppRadii.small),
          child: figure,
        ),
      ),
    );
  }
}

class const _MarkPainter(final FigureMark mark, final AppColors colors)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    final center = size.center(Offset.zero);
    if (mark != .overGoal) {
      canvas.drawRRect(shape.inflate(2), Paint()..color = colors.groove);
    }
    switch (mark) {
      case .eaten:
        final parts = [colors.protein, colors.fat, colors.carbs];
        for (final (index, color) in parts.indexed) {
          canvas.drawArc(
            Offset.zero & size,
            (index / 3 * 2 - 0.5) * math.pi,
            2 / 3 * math.pi,
            true,
            Paint()..color = color,
          );
        }
      case .overGoal:
        canvas
          ..clipRRect(shape)
          ..drawRRect(shape, Paint()..color = colors.text);
        final stripe = Paint()
          ..color = colors.background
          ..strokeWidth = 2;
        for (var x = -size.height; x < size.width + size.height; x += 4.5) {
          canvas.drawLine(
            Offset(x, size.height + 1),
            Offset(x + size.height / 2 + 1, -1),
            stripe,
          );
        }
      case .usualBurn:
        canvas.drawCircle(
          center,
          size.height / 2 - 1.25,
          Paint()
            ..color = colors.burned
            ..style = .stroke
            ..strokeWidth = 2.5,
        );
      case .burned:
        canvas.drawCircle(
          center,
          size.height / 2,
          Paint()..color = colors.burned,
        );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.mark != mark || old.colors != colors;
}
