import 'dart:math';

import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final _root = WidgetbookRoot(children: useCases);

final Iterable<WidgetbookUseCase> allUseCases = _root.leaves
    .cast<WidgetbookUseCase>();

/// Shows a use case on a phone whose screen is as high as the page, so that
/// nothing is left out. A page that opens in its middle gets a usual screen:
/// it's about how the page looks while it scrolls.
Future<void> pumpUseCase(
  WidgetTester tester,
  WidgetbookUseCase useCase,
  ThemeData theme, {
  double width = 390,
  double textScale = 1,
  Widget Function(Widget app)? around,
}) async {
  tester.view
    ..physicalSize = Size(width, 844)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final app = MaterialApp(
    debugShowCheckedModeBanner: false,
    home: WidgetbookScope(
      state: WidgetbookState(root: _root),
      child: inTheme(theme, Builder(builder: useCase.build)),
    ),
  );
  await tester.pumpWidget(around == null ? app : around(app));

  final hidden = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .map((scrollable) => scrollable.position)
      .where((position) => position.axis == .vertical && position.pixels == 0)
      .fold<double>(0, (most, position) => max(most, position.maxScrollExtent));
  tester.view.physicalSize += Offset(0, hidden);
  await tester.pumpAndSettle();
}
