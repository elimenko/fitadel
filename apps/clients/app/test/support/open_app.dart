import 'package:fitadel/app.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the app on a phone
Future<void> openApp(
  WidgetTester tester, {
  Size screen = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: FitadelApp()));
  await tester.pumpAndSettle();
}

/// Taps the name of a main page in the bar
Future<void> goTo(WidgetTester tester, String page) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(page)),
  );
  await tester.pumpAndSettle();
}

/// Presses the back button of the phone
Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// The title of the page that is open
String openPage(WidgetTester tester) =>
    tester.widget<PageHeader>(find.byType(PageHeader)).title;
