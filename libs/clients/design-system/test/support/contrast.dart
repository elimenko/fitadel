import 'package:material_ui/material_ui.dart';

/// How well one colour can be told from another: 1 is not at all, 21 is black
/// on white (WCAG 2.2)
double contrast(Color a, Color b) {
  final luminances = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (luminances.last + 0.05) / (luminances.first + 0.05);
}
