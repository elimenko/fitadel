/// Compares every use case of the playground, in every theme, with its approved
/// picture. After a change on purpose: `pnpm nx goldens-update widgetbook`,
/// look at the changed pictures, commit them.
library;

import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

/// Letters are drawn with the help of the operating system, so they look a
/// little different on macOS and on the Linux of CI. Under a perspective,
/// Flutter's engine draws their outlines itself. This one is too weak to move
/// a pixel.
final Matrix4 _sameLettersEverywhere = Matrix4.identity()
  ..setEntry(3, 0, 1e-12);

void main() {
  final root = WidgetbookRoot(children: useCases);
  for (final useCase in root.leaves.cast<WidgetbookUseCase>()) {
    group(useCase.path, () {
      for (final MapEntry(key: name, value: theme) in themes.entries) {
        testWidgets(name, (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            Transform(
              transform: _sameLettersEverywhere,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                home: WidgetbookScope(
                  state: WidgetbookState(root: root),
                  child: inTheme(theme, Builder(builder: useCase.build)),
                ),
              ),
            ),
          );

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/${useCase.path}/$name.png'),
          );
        });
      }
    });
  }
}
