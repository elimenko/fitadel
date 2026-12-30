// GENERATED from libs/shared/design-tokens: change the files there and run
// `pnpm nx tokens-generate design-tokens`.
// dart format off
// ignore_for_file: type=lint

import 'dart:ui';

import 'package:fitadel_design_system/src/generated/tokens.dart';

/// Fitadel's logo: lines with round ends
abstract final class Logo {
  static const size = Size(36.0, 20.0);
  static const lineWidth = 5.0;

  /// The lines from back to front, each as the `d` of an SVG path
  static List<(Color, String)> lines(AppColors colors) => [
    (colors.burned, 'M3.4 17a14.6 14.6 0 0 1 29.2 0'),
    (colors.accent, 'M10.8 17a7.2 7.2 0 0 1 9.7-6.8'),
  ];
}
