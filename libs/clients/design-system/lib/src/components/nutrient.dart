import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/painting.dart';

/// What people follow besides calories, each with its own colour
enum Nutrient {
  protein,
  carbs,
  fat,
  fibre;

  Color colorIn(AppColors colors) => switch (this) {
    protein => colors.protein,
    carbs => colors.carbs,
    fat => colors.fat,
    fibre => colors.fibre,
  };
}
