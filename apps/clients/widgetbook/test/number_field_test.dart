import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Here and not next to the component, because only the tests of the
  // playground use our real font
  for (final large in [true, false]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('NumberField has room for four digits '
          '(large: $large, letters x $textScale)', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(.dark, .sky),
            home: Material(
              child: NumberField(
                value: 6666, // the widest digits of our font
                onChanged: (_) {},
                label: 'Goal',
                unit: 'kcal',
                large: large,
              ),
            ),
          ),
        );

        final digits = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(digits.renderEditable.maxScrollExtent, 0);
      });
    }
  }
}
