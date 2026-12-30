/// The scenarios of openspec/specs/app/navigation
library;

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/open_app.dart';

void main() {
  /// The name that the bar marks as the open page, also for screen readers
  void expectMarked(WidgetTester tester, String page) {
    for (final name in ['Diary', 'Goals', 'Settings']) {
      final label = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(name),
      );
      expect(
        tester.getSemantics(label),
        isSemantics(isSelected: name == page),
        reason: name,
      );
    }
  }

  testWidgets('Opening the app', (tester) async {
    await openApp(tester);

    expect(openPage(tester), 'Diary');
    expectMarked(tester, 'Diary');

    await goTo(tester, 'Settings');
    expect(openPage(tester), 'Settings');
  });

  testWidgets('Going to another main page', (tester) async {
    await openApp(tester);

    await goTo(tester, 'Goals');

    expect(openPage(tester), 'Goals');
    expectMarked(tester, 'Goals');
  });

  testWidgets('Coming back to a page', (tester) async {
    // Low enough for the page to scroll
    await openApp(tester, screen: const Size(390, 160));
    double place() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(AppPage),
            matching: find.byType(Scrollable),
          ),
        )
        .position
        .pixels;
    await goTo(tester, 'Settings');
    await tester.drag(find.byType(AppPage), const Offset(0, -10));
    await tester.pumpAndSettle();
    final left = place();
    expect(left, greaterThan(0));

    await goTo(tester, 'Diary');
    expect(place(), 0);
    await goTo(tester, 'Settings');

    expect(place(), left);
  });

  group('adding food', () {
    Future<void> openAddFood(WidgetTester tester) async {
      await openApp(tester);
      await goTo(tester, 'Goals');
      await tester.tap(find.bySemanticsLabel('Add food'));
      await tester.pumpAndSettle();
      expect(openPage(tester), 'Add food');
    }

    testWidgets('Opening and closing Add food', (tester) async {
      await openAddFood(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(openPage(tester), 'Goals');
    });

    testWidgets('Back from Add food', (tester) async {
      await openAddFood(tester);

      await goBack(tester);

      expect(openPage(tester), 'Goals');
    });
  });

  testWidgets('Back from another main page', (tester) async {
    await openApp(tester);
    await goTo(tester, 'Goals');

    await goBack(tester);

    expect(openPage(tester), 'Diary');
  });

  testWidgets('Back from the Diary', (tester) async {
    final calls = <String>[];
    final phone = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call.method);
        return null;
      });
    addTearDown(
      () => phone.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await openApp(tester);
    // Also after other pages were open
    await goTo(tester, 'Goals');
    await goBack(tester);
    expect(calls, isNot(contains('SystemNavigator.pop')));

    await goBack(tester);

    expect(calls, contains('SystemNavigator.pop'));
  });
}
