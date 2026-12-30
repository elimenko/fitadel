import 'dart:math' as math;

import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A choice of one from two to four options that are all visible
class const Segments<T extends Object>({
  /// The words for each value
  required final Map<T, String> options,
  required final T selected,
  required final ValueChanged<T> onChanged,

  /// What is chosen, such as "Theme". Screen readers say it before each option.
  final String? label,

  /// Smaller, and only as wide as its words: for a choice next to a field
  final bool compact = false,
  super.key,
}) extends StatelessWidget {
  // The groove of a compact one is 44 high, but it reacts to a finger on 48
  double get _outside => compact ? 2 : 0;

  double get _inside => compact ? 3 : AppSpacing.xs;

  double get _besideWords => compact ? AppSpacing.md : AppSpacing.sm;

  TextStyle get _style => compact ? AppTextStyles.label : AppTextStyles.body;

  TextStyle get _selectedStyle => _style.copyWith(fontWeight: .w700);

  /// How much smaller the words must be to fit. It's the same for all of them,
  /// so that no option looks less important.
  double _shrink(BuildContext context, double maxWidth) {
    final widths = options.values.map(
      (words) => TextPainter.computeWidth(
        text: TextSpan(text: words, style: _selectedStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      ),
    );
    final room = maxWidth - 2 * _inside - 2 * _besideWords * options.length;
    final needed = compact
        ? widths.reduce((a, b) => a + b)
        : widths.reduce(math.max) * options.length;
    // A bit less than all of the room, because of rounding
    return math.min(1, (room - 1) / needed);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final colors = context.colors;
      final shrink = _shrink(context, box.maxWidth);
      return Stack(
        children: [
          Positioned.fill(
            top: _outside,
            bottom: _outside,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.well,
                shape: StadiumBorder(side: BorderSide(color: colors.outline)),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _inside),
            child: Material(
              type: .transparency,
              child: Row(
                mainAxisSize: compact ? .min : .max,
                children: [
                  for (final MapEntry(key: value, value: words)
                      in options.entries)
                    if (compact)
                      _segment(colors, value, words, shrink)
                    else
                      Expanded(child: _segment(colors, value, words, shrink)),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _segment(AppColors colors, T value, String words, double shrink) {
    final isSelected = value == selected;
    return Semantics(
      label: label,
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: InkWell(
        onTap: () => onChanged(value),
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: BoxConstraints(minHeight: compact ? 38 : 44),
          margin: EdgeInsets.symmetric(vertical: _outside + _inside),
          padding: EdgeInsets.symmetric(
            horizontal: _besideWords,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: isSelected ? colors.selected : Colors.transparent,
          ),
          alignment: .center,
          child: Text(
            words,
            maxLines: 1,
            softWrap: false,
            style: isSelected
                ? _selectedStyle.apply(
                    color: colors.onSelected,
                    fontSizeFactor: shrink,
                  )
                : _style
                      .copyWith(fontWeight: .w500)
                      .apply(color: colors.text, fontSizeFactor: shrink),
          ),
        ),
      ),
    );
  }
}
