import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/widgets.dart';

/// Where calories come from. Only the ratio between the numbers matters.
@immutable
class const EnergySplit({
  final num protein = 0,
  final num carbs = 0,
  final num fat = 0,

  /// Foods without nutrient details
  final num unknown = 0,
}) {
  num get _total => protein + carbs + fat + unknown;

  /// The parts that aren't empty, each with its share of the whole and its
  /// colour
  List<({double share, Color color})> parts(AppColors colors) => [
    for (final (amount, color) in [
      (protein, colors.protein),
      (carbs, colors.carbs),
      (fat, colors.fat),
      (unknown, colors.unknownNutrients),
    ])
      if (amount > 0) (share: amount / _total, color: color),
  ];

  @override
  bool operator ==(Object other) =>
      other is EnergySplit &&
      other.protein == protein &&
      other.carbs == carbs &&
      other.fat == fat &&
      other.unknown == unknown;

  @override
  int get hashCode => Object.hash(protein, carbs, fat, unknown);
}

/// An [EnergySplit] as a thin line, for a meal or a goal. It only decorates:
/// the numbers must be in words nearby, or one tap away.
class const EnergySplitBar(
  final EnergySplit split, {
  final double height = 3,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 3,
    children: [
      for (final (:share, :color) in split.parts(context.colors))
        Expanded(
          flex: (share * 1000).round(),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: color,
              shape: const StadiumBorder(),
            ),
            child: SizedBox(height: height),
          ),
        ),
    ],
  );
}
