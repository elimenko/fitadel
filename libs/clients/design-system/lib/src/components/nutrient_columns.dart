import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/widgets.dart';

/// Nutrients next to each other, or in two rows when they get too narrow
class const NutrientColumns({
  required final List<Widget> children,

  /// The width one of them needs, with letters of the usual size
  required final double narrowest,
  required final double spacing,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final count = children.length;
      final needed =
          MediaQuery.textScalerOf(context).scale(narrowest) * count +
          spacing * (count - 1);
      final columns = box.maxWidth >= needed ? count : 2;
      return Column(
        mainAxisSize: .min,
        spacing: AppSpacing.lg,
        children: [
          for (var first = 0; first < count; first += columns)
            Row(
              crossAxisAlignment: .start,
              spacing: spacing,
              children: [
                for (final child in children.skip(first).take(columns))
                  Expanded(child: child),
              ],
            ),
        ],
      );
    },
  );
}
