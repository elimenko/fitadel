import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_component.dart';

void main() {
  group('EnergyArcs', () {
    Widget arcs({required Widget child, TapAction? action}) => EnergyArcs(
      eaten: 1025,
      split: const EnergySplit(protein: 272, carbs: 500, fat: 225),
      burned: 2400,
      isUsualBurn: true,
      action: action,
      child: child,
    );

    testWidgets('are one button with words for all of it', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await pumpComponent(
        tester,
        arcs(
          action: (
            label: '1,375 kcal deficit, 57%. Change burned calories',
            onTap: () => taps++,
          ),
          child: const ArcsNumber(value: '1,375', label: 'kcal deficit, 57%'),
        ),
      );

      await tester.tap(find.text('1,375'));

      expect(taps, 1);
      expect(
        find.semantics.byLabel(RegExp('kcal deficit')),
        findsOne,
        reason: 'the number itself would only repeat it',
      );
      semantics.dispose();
    });

    testWidgets('show eaten calories without nutrient details too', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const EnergyArcs(
          eaten: 300,
          split: EnergySplit(),
          burned: 2400,
          isUsualBurn: true,
          child: ArcsNumber(value: '2,100', label: 'kcal deficit'),
        ),
      );

      final arcs = find.byType(EnergyArcs);
      final grey = tester.element(arcs).colors.unknownNutrients;
      expect(
        arcs,
        paints..something(
          (method, arguments) =>
              method == #drawArc &&
              (arguments.last as Paint).color.toARGB32() == grey.toARGB32(),
        ),
      );
    });

    testWidgets('take a number over the one that is there', (tester) async {
      int? burned;
      var isDone = false;
      await pumpComponent(
        tester,
        arcs(
          child: ArcsField(
            label: 'Burned today',
            value: 2400,
            onChanged: (value) => burned = value,
            onSubmitted: () => isDone = true,
            caption: 'whole day, including at rest',
          ),
        ),
      );
      await tester.pump();

      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);
      expect(
        field.textEditingValue.selection.textInside('2400'),
        '2400',
        reason: 'so that typing replaces all of it',
      );

      tester.testTextInput.enterText('2650');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(burned, 2650);
      expect(isDone, isTrue);
    });
  });

  testWidgets('EnergyFigures keep their numbers on one line', (tester) async {
    await pumpComponent(
      tester,
      const EnergyFigures([
        EnergyFigure(label: 'Eaten', value: '1,025'),
        EnergyFigure(label: 'A label that needs two lines', value: '2,400'),
      ]),
      width: 220,
    );

    expect(
      tester.getCenter(find.text('1,025')).dy,
      tester.getCenter(find.text('2,400')).dy,
    );
  });

  testWidgets('NutrientBars take two rows where one is too narrow', (
    tester,
  ) async {
    final bars = NutrientBars([
      for (final nutrient in Nutrient.values)
        NutrientBar(
          nutrient: nutrient,
          label: nutrient.name,
          amount: 10,
          target: 30,
          unit: 'g',
        ),
    ]);
    double top(Nutrient nutrient) =>
        tester.getTopLeft(find.text(nutrient.name)).dy;

    // A phone 360 wide
    await pumpComponent(tester, bars, width: 360 - 2 * 20);
    expect(top(.fibre), top(.protein));

    await pumpComponent(tester, bars, width: 280);
    expect(top(.carbs), top(.protein));
    expect(top(.fat), greaterThan(top(.protein)));
  });

  group('NutrientAmounts', () {
    NutrientAmounts amounts({String? fibre}) => NutrientAmounts([
      for (final (nutrient, label, amount) in [
        (Nutrient.protein, 'Белки', '104'),
        (Nutrient.carbs, 'Углеводы', '318'),
        (Nutrient.fat, 'Жиры', '120'),
        (Nutrient.fibre, 'Клетчатка', fibre),
      ])
        NutrientAmount(
          nutrient: nutrient,
          label: label,
          amount: amount,
          unit: 'г',
          unknownLabel: 'неизвестно',
        ),
    ]);

    testWidgets('say in words what is not known', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, amounts());

      expect(find.text('–'), findsOne);
      expect(find.semantics.byLabel('Клетчатка\nнеизвестно'), findsOne);
      expect(find.semantics.byLabel('Белки\n104 г'), findsOne);
      semantics.dispose();
    });

    testWidgets('take one row in a card on a phone 360 wide', (tester) async {
      await pumpComponent(tester, amounts(fibre: '40'), width: 360 - 2 * 36);

      double top(String label) => tester.getTopLeft(find.text(label)).dy;
      expect(top('Клетчатка'), top('Белки'));
    });
  });
}
