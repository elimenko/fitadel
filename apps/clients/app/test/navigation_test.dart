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
    await openApp(tester, screen: const Size(390, 460));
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
    await tester.drag(find.byType(AppPage), const Offset(0, -30));
    await tester.pumpAndSettle();
    final left = place();
    expect(left, greaterThan(0));

    await goTo(tester, 'Diary');
    expect(place(), 0);
    await goTo(tester, 'Settings');

    expect(place(), left);
  });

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

  group('going back', () {
    /// What the app has told the phone, by the name of the call
    final told = <String, Object?>{};

    setUp(() {
      told.clear();
      final phone =
          TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
              told[call.method] = call.arguments;
              return null;
            });
      addTearDown(
        () => phone.setMockMethodCallHandler(SystemChannels.platform, null),
      );
    });

    /// Whether the phone asks the app. If not, newer ones just close it.
    Object? asksTheApp() => told['SystemNavigator.setFrameworkHandlesBack'];

    testWidgets('Back from Add food', (tester) async {
      await openAddFood(tester);
      expect(asksTheApp(), isTrue);

      await goBack(tester);

      expect(openPage(tester), 'Goals');
    });

    testWidgets('Back from another main page', (tester) async {
      await openApp(tester);
      await goTo(tester, 'Goals');
      expect(asksTheApp(), isTrue);

      await goBack(tester);

      expect(openPage(tester), 'Diary');
    });

    testWidgets('Back from the Diary', (tester) async {
      await openApp(tester);
      // Also after other pages were open
      await goTo(tester, 'Goals');
      await goBack(tester);
      expect(asksTheApp(), isFalse);
      expect(told, isNot(contains('SystemNavigator.pop')));

      // Older phones ask every time
      await goBack(tester);

      expect(told, contains('SystemNavigator.pop'));
    });
  });
}
