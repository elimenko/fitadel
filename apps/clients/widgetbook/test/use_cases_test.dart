/// Can everybody use it? Goes through the whole playground, so a new use case
/// is checked without a test of its own.
library;

import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_use_case.dart';

void main() {
  final theme = themes['dark']!;

  for (final useCase in allUseCases) {
    group(useCase.path, () {
      testWidgets('has large touch targets with labels', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpUseCase(tester, useCase, theme);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });

      // Anything that doesn't fit its place throws, which fails these two
      testWidgets('fits a narrow phone', (tester) async {
        await pumpUseCase(tester, useCase, theme, width: 320);
      });

      testWidgets('fits letters twice as large', (tester) async {
        await pumpUseCase(tester, useCase, theme, textScale: 2);
      });
    });
  }
}
