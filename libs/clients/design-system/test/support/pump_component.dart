import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a component in our theme, in the middle of a phone's screen
Future<void> pumpComponent(
  WidgetTester tester,
  Widget component, {
  double width = 350,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildAppTheme(.dark, .sky),
    home: Material(
      child: Center(
        child: SizedBox(width: width, child: component),
      ),
    ),
  ),
);
