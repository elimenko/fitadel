/// What stays in one row on a phone 360 wide, as many Android phones are. The
/// pictures are 390 wide, and `use_cases_test.dart` finds only what overflows.
library;

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_use_case.dart';

void main() {
  Future<void> open(WidgetTester tester, String path) => pumpUseCase(
    tester,
    allUseCases.singleWhere((useCase) => useCase.path == path),
    themes['dark']!,
    width: 360,
  );
  double middle(WidgetTester tester, Finder finder) =>
      tester.getCenter(finder).dy;

  testWidgets('the amount of a food and "Remove"', (tester) async {
    await open(tester, 'examples/add-food/usual-foods');

    expect(
      middle(tester, find.text('Remove')),
      middle(tester, find.byType(AmountStepper)),
    );
  });

  for (final path in ['usual-day', 'in-russian']) {
    testWidgets('the nutrients of the diary, $path', (tester) async {
      await open(tester, 'examples/diary/$path');

      final bars = find.byType(NutrientBar);
      expect(bars, findsNWidgets(4));
      expect(middle(tester, bars.last), middle(tester, bars.first));
    });
  }
}
