import 'dart:math' as math;

import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

enum WeekDayState {
  /// Something was eaten and logged
  logged,

  /// The day is over, and nothing was logged
  missed,

  /// Still to come
  ahead,
}

@immutable
class const WeekDay({
  /// "M"
  required final String letter,

  /// "21"
  required final String date,
  required final WeekDayState state,

  /// For screen readers: "Monday 21 December, logged"
  required final String label,
  final bool isToday = false,
});

/// The seven days of a week, to choose one
class const WeekStrip({
  required final List<WeekDay> days,

  /// Its place in [days], or null when the chosen day is in another week
  required final int? selected,
  required final ValueChanged<int> onSelected,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    type: .transparency,
    child: Row(
      children: [
        for (final (index, day) in days.indexed)
          Expanded(
            child: _Day(
              day,
              isSelected: index == selected,
              onTap: () => onSelected(index),
            ),
          ),
      ],
    ),
  );
}

class const _Day(
  final WeekDay day, {
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Seven columns leave no room for larger letters
    final text = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final circle = text.scale(36);
    return Semantics(
      button: true,
      selected: isSelected,
      label: day.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: .circular(AppRadii.small),
        child: Column(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Text(
              day.letter,
              textScaler: text,
              style: day.isToday
                  ? AppTextStyles.caption.copyWith(fontWeight: .w700)
                  : AppTextStyles.caption.copyWith(color: colors.textSoft),
            ),
            CustomPaint(
              painter: _DayPainter(
                fill: isSelected
                    ? colors.selected
                    : day.state == .logged
                    ? colors.controlOnBackground
                    : null,
                dashes: !isSelected && day.state == .missed
                    ? colors.outlineStrong
                    : null,
              ),
              child: SizedBox.square(
                dimension: circle,
                child: Center(
                  child: Text(
                    day.date,
                    textScaler: text,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: isSelected ? .w700 : .w500,
                      color: isSelected ? colors.onSelected : null,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _DayPainter({
  required final Color? fill,
  required final Color? dashes,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    if (fill case final fill?) {
      canvas.drawCircle(center, radius, Paint()..color = fill);
    }
    if (dashes case final dashes?) {
      const count = 20;
      const step = 2 * math.pi / count;
      for (var i = 0; i < count; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - 0.75),
          i * step,
          step * 0.6,
          false,
          Paint()
            ..color = dashes
            ..style = .stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DayPainter old) =>
      old.fill != fill || old.dashes != dashes;
}
