import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_component.dart';

void main() {
  testWidgets('WeekStrip tells which day was tapped', (tester) async {
    final semantics = tester.ensureSemantics();
    final chosen = <int>[];
    await pumpComponent(
      tester,
      WeekStrip(
        days: [
          for (var i = 0; i < 7; i++)
            WeekDay(
              letter: 'D',
              date: '${21 + i}',
              state: .logged,
              label: 'Day ${21 + i}, logged',
            ),
        ],
        selected: 6,
        onSelected: chosen.add,
      ),
    );

    await tester.tap(find.text('23'));

    expect(chosen, [2]);
    expect(
      find.semantics.byLabel('Day 27, logged'),
      isSemantics(isButton: true, isSelected: true),
    );
    semantics.dispose();
  });
}
