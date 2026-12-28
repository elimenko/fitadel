import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppPage', () {
    for (final (theme, icons) in [
      (Brightness.dark, Brightness.light),
      (Brightness.light, Brightness.dark),
    ]) {
      testWidgets('keeps the clock and the buttons of the phone readable when '
          '${theme.name}', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(theme, .sky),
            home: const AppPage(daytime: .midday, children: []),
          ),
        );
        await tester.pump();

        final bars = SystemChrome.latestStyle!;
        expect(bars.statusBarIconBrightness, icons);
        expect(bars.systemNavigationBarIconBrightness, icons);
      });
    }

    testWidgets('fills the screen with its sky when it is short', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(.dark, .sky),
          home: const AppPage(
            daytime: .midday,
            bottomBar: BottomBar(child: Text('Done')),
            children: [Text('Short')],
          ),
        ),
      );

      final sky = tester.getRect(find.byType(AppBackground));
      final bar = tester.getRect(find.byType(BottomBar));
      expect(sky.top, 0);
      expect(sky.bottom, bar.top);
    });
  });
}
