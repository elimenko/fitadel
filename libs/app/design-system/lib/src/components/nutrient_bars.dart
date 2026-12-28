import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/nutrient.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/widgets.dart';

/// The bars of a day next to each other, or in two rows when they get too
/// narrow
class const NutrientBars(final List<NutrientBar> bars, {super.key})
    extends StatelessWidget {
  static const _spacing = 14.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final text = MediaQuery.textScalerOf(context);
      final narrowest = text.scale(70);
      final inOneRow =
          box.maxWidth >=
          narrowest * bars.length + _spacing * (bars.length - 1);
      final columns = inOneRow ? bars.length : 2;
      return Column(
        mainAxisSize: .min,
        spacing: AppSpacing.lg,
        children: [
          for (var first = 0; first < bars.length; first += columns)
            Row(
              crossAxisAlignment: .start,
              spacing: _spacing,
              children: [
                for (final bar in bars.skip(first).take(columns))
                  Expanded(child: bar),
              ],
            ),
        ],
      );
    },
  );
}

/// How much of a nutrient was eaten, and how much it should be
class const NutrientBar({
  required final Nutrient nutrient,
  required final String label,
  required final int amount,
  required final String unit,

  /// Null when this person has set none
  final int? target,

  /// Whether some foods came without nutrient details, so that there was more
  final bool isIncomplete = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 7,
        children: [
          Text(
            label,
            style: AppTextStyles.label.copyWith(fontWeight: .w500),
            maxLines: 1,
            overflow: .ellipsis,
          ),
          CustomPaint(
            size: const Size.fromHeight(6),
            painter: _BarPainter(
              amount: amount,
              target: target,
              color: nutrient.colorIn(colors),
              colors: colors,
            ),
          ),
          Text.rich(
            TextSpan(
              style: AppTextStyles.caption.copyWith(
                color: colors.textSoft,
                fontWeight: .w400,
              ),
              children: [
                TextSpan(
                  text: isIncomplete ? '$amount+' : '$amount',
                  style: AppTextStyles.labelStrong.copyWith(color: colors.text),
                ),
                TextSpan(text: target == null ? ' $unit' : ' / $target $unit'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _BarPainter({
  required final int amount,
  required final int? target,
  required final Color color,
  required final AppColors colors,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    RRect bar(double from, double to) =>
        RRect.fromLTRBR(from, 0, to, size.height, radius);

    final target = this.target;
    if (target == null) {
      // Nothing to fill: a short mark only shows the colour
      canvas
        ..drawRRect(bar(0, 16).inflate(2), Paint()..color = colors.rim)
        ..drawRRect(bar(0, 16), Paint()..color = color);
      return;
    }
    if (amount <= target) {
      canvas
        ..drawRRect(bar(0, size.width), Paint()..color = colors.groove)
        ..drawRRect(
          bar(0, size.width).deflate(0.5),
          Paint()
            ..color = colors.outline
            ..style = .stroke,
        );
      if (amount > 0) {
        final end = size.width * amount / target;
        canvas.drawRRect(
          bar(0, end < size.height ? size.height : end),
          Paint()..color = color,
        );
      }
      return;
    }

    // More than the target: stripes after its mark, as on the arcs
    final mark = size.width * target / amount;
    canvas
      ..drawRRect(bar(0, size.width).inflate(2), Paint()..color = colors.rim)
      ..save()
      ..clipRRect(bar(0, size.width))
      ..drawRRect(bar(0, size.width), Paint()..color = color);
    for (var x = mark; x < size.width; x += 5) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 2, size.height),
        Paint()..color = colors.stripe,
      );
    }
    canvas
      ..restore()
      ..drawRect(
        Rect.fromLTWH(mark - 1, -3, 1.5, size.height + 6),
        Paint()..color = colors.text,
      );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.amount != amount ||
      old.target != target ||
      old.color != color ||
      old.colors != colors;
}
