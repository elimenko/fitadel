import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_component.dart';

void main() {
  group('Segments', () {
    testWidgets('tell which option was tapped', (tester) async {
      final chosen = <String>[];
      await pumpComponent(
        tester,
        Segments(
          options: const {'a': 'Deficit', 'b': 'Surplus'},
          selected: 'a',
          onChanged: chosen.add,
        ),
      );

      await tester.tap(find.text('Surplus'));

      expect(chosen, ['b']);
    });

    testWidgets('tell screen readers which one is chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        Segments(
          options: const {'a': 'Deficit', 'b': 'Surplus'},
          selected: 'a',
          onChanged: (_) {},
          label: 'Goal',
        ),
      );

      expect(
        tester.getSemantics(find.text('Deficit')),
        isSemantics(
          label: 'Goal\nDeficit',
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Surplus')),
        isSemantics(
          label: 'Goal\nSurplus',
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('make all words smaller when one does not fit', (tester) async {
      await pumpComponent(
        tester,
        Segments(
          options: const ['Breakfast', 'Lunch', 'Dinner', 'Snack'].asMap(),
          selected: 0,
          onChanged: (_) {},
        ),
        width: 280,
      );

      final sizes = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.style!.fontSize)
          .toSet();
      expect(sizes, hasLength(1));
      expect(sizes.single, lessThan(AppTextStyles.body.fontSize!));
      for (final word in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      )) {
        expect(
          word.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(word.size.width),
          reason: '"${word.text.toPlainText()}" must not be cut off',
        );
      }
    });
  });

  group('NumberField', () {
    late List<int?> typed;
    setUp(() => typed = []);

    Widget field(int? value, {int maxDigits = 4}) => NumberField(
      value: value,
      onChanged: typed.add,
      label: 'Protein',
      unit: 'g',
      maxDigits: maxDigits,
    );

    testWidgets('gives the typed number, and null when empty', (tester) async {
      await pumpComponent(tester, field(140));

      await tester.enterText(find.byType(TextField), '95');
      await tester.enterText(find.byType(TextField), '');

      expect(typed, [95, null]);
    });

    testWidgets('takes only digits, and not too many', (tester) async {
      await pumpComponent(tester, field(null, maxDigits: 3));

      await tester.enterText(find.byType(TextField), '-12.345');

      expect(typed, [123]);
    });

    testWidgets('shows a number that changes from outside', (tester) async {
      await pumpComponent(tester, field(95));
      await pumpComponent(tester, field(105));

      final shown = tester
          .state<EditableTextState>(find.byType(EditableText))
          .textEditingValue;
      expect(shown.text, '105');
      expect(
        shown.selection,
        const TextSelection.collapsed(offset: 3),
        reason: 'the next digit goes to the end',
      );
    });

    testWidgets('leaves alone what someone is typing', (tester) async {
      await pumpComponent(tester, field(null));

      await tester.enterText(find.byType(TextField), '05');
      await pumpComponent(tester, field(5));

      expect(find.text('05'), findsOneWidget);
    });

    testWidgets('is typed over after a tap, and corrected after two', (
      tester,
    ) async {
      TextSelection selection() => tester
          .state<EditableTextState>(find.byType(EditableText))
          .textEditingValue
          .selection;
      await pumpComponent(tester, field(400));

      await tester.tap(find.byType(TextField));
      await tester.pump(const Duration(seconds: 1));
      expect(selection().textInside('400'), '400');

      await tester.tap(find.byType(TextField));
      await tester.pump(const Duration(seconds: 1));
      expect(selection().isCollapsed, isTrue);
    });

    testWidgets('has a name with its unit for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, field(140));

      expect(
        tester.getSemantics(find.byType(EditableText)),
        isSemantics(isTextField: true, label: 'Protein, g', value: '140'),
      );
      semantics.dispose();
    });
  });

  group('AmountStepper', () {
    late List<int?> amounts;
    setUp(() => amounts = []);

    Widget stepper(int? value) => AmountStepper(
      value: value,
      onChanged: amounts.add,
      step: 10,
      label: 'Amount of rice',
      unit: 'g',
      lessLabel: '10 g less',
      moreLabel: '10 g more',
    );

    testWidgets('changes the amount in steps', (tester) async {
      await pumpComponent(tester, stepper(150));

      await tester.tap(find.byTooltip('10 g more'));
      await tester.tap(find.byTooltip('10 g less'));

      expect(amounts, [160, 140]);
    });

    testWidgets('never goes down to nothing', (tester) async {
      await pumpComponent(tester, stepper(10));

      await tester.tap(find.byTooltip('10 g less'));

      expect(amounts, isEmpty);
    });

    testWidgets('starts from an empty field too', (tester) async {
      await pumpComponent(tester, stepper(null));

      await tester.tap(find.byTooltip('10 g more'));

      expect(amounts, [10]);
    });
  });
}
