import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppPage', () {
    for (final (brightness, statusBar) in [
      (Brightness.dark, SystemUiOverlayStyle.light),
      (Brightness.light, SystemUiOverlayStyle.dark),
    ]) {
      testWidgets('keeps the clock of the phone readable when '
          '${brightness.name}', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(brightness, .sky),
            home: const AppPage(daytime: .midday, children: []),
          ),
        );
        await tester.pump();

        expect(SystemChrome.latestStyle, statusBar);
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
