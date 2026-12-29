import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/dot.dart';
import 'package:fitadel_design_system/src/components/nutrient.dart';
import 'package:fitadel_design_system/src/components/nutrient_columns.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/widgets.dart';

/// What a food contains, on a card. For a whole day there are `NutrientBars`.
class const NutrientAmounts(final List<NutrientAmount> amounts, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => NutrientColumns(
    // "Клетчатка", so that a card on a phone 360 wide has one row
    narrowest: 64,
    spacing: AppSpacing.sm,
    children: amounts,
  );
}

/// How much of a nutrient a food contains
class const NutrientAmount({
  required final Nutrient nutrient,
  required final String label,

  /// "47", or null when it isn't known: then there is a dash
  required final String? amount,
  required final String unit,

  /// The dash in words, for screen readers: "not known"
  required final String unknownLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final soft = colors.textSoft;
    final amount = this.amount;
    return MergeSemantics(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            label,
            style: AppTextStyles.label.copyWith(color: soft),
            maxLines: 1,
            overflow: .ellipsis,
          ),
          Row(
            spacing: 6,
            children: [
              Dot(nutrient.colorIn(colors)),
              Flexible(
                child: amount == null
                    ? Text(
                        '–',
                        semanticsLabel: unknownLabel,
                        style: AppTextStyles.labelStrong.copyWith(color: soft),
                      )
                    : Text.rich(
                        TextSpan(
                          text: amount,
                          style: AppTextStyles.labelStrong,
                          children: [
                            TextSpan(
                              text: ' $unit',
                              style: AppTextStyles.caption.copyWith(
                                color: soft,
                                fontWeight: .w400,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
