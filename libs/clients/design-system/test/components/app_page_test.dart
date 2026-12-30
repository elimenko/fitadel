import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/colors_of.dart';
import '../support/contrast.dart';
import '../support/sky_at.dart';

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
        // Before Android 15 the page ends above the buttons, and this is what
        // they lie on
        final ink = icons == .light ? Colors.white : Colors.black;
        final behind = bars.systemNavigationBarColor!;
        expect(behind.a, 1);
        expect(contrast(ink, behind), greaterThan(4.5));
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

    group('with a footer', () {
      Future<void> open(WidgetTester tester, {required double content}) async {
        tester.view
          ..physicalSize = const Size(390, 844)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(bottom: 20);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(.dark, .sky),
            home: AppPage(
              daytime: .midday,
              footer: const SizedBox(key: Key('footer'), height: 60),
              children: [SizedBox(key: const Key('content'), height: content)],
            ),
          ),
        );
      }

      Rect rect(WidgetTester tester, String key) =>
          tester.getRect(find.byKey(Key(key)));

      testWidgets('puts it at the lower end of the screen', (tester) async {
        await open(tester, content: 100);

        expect(rect(tester, 'content').top, AppSpacing.xxl);
        expect(rect(tester, 'footer').bottom, 844 - 20 - AppSpacing.xxl);
        expect(rect(tester, 'footer').left, AppSpacing.xl);
      });

      testWidgets('puts it after the content when the screen is too low', (
        tester,
      ) async {
        await open(tester, content: 1000);
        final between =
            rect(tester, 'footer').top - rect(tester, 'content').bottom;
        expect(between, AppSpacing.xxl);

        await tester.drag(find.byType(AppPage), const Offset(0, -2000));
        await tester.pumpAndSettle();

        expect(rect(tester, 'footer').bottom, 844 - 20 - AppSpacing.xxl);
      });
    });

    group('below the clock of the phone', () {
      const statusBar = 40.0;

      /// Where the clock and the symbols are: 16 high, in the middle of the bar
      final clock = [
        for (var y = 12.0; y < 28; y += 4)
          for (final x in [40.0, 195.0, 350.0]) Offset(x, y),
      ];

      Future<void> open(
        WidgetTester tester,
        ThemeData theme,
        List<Widget> children,
      ) async {
        tester.view
          ..physicalSize = const Size(390, 844)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: statusBar);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: RepaintBoundary(
              child: AppPage(daytime: .midday, children: children),
            ),
          ),
        );
      }

      Future<void> scroll(WidgetTester tester, double distance) async {
        await tester.drag(find.byType(AppPage), Offset(0, -distance));
        await tester.pumpAndSettle();
      }

      for (final brightness in Brightness.values) {
        // The phone writes in white on a dark app and in black on a light one,
        // so nothing is worse below it than the same colour
        final ink = brightness == .dark ? Colors.white : Colors.black;
        final page = [
          ColoredBox(color: ink, child: const SizedBox(height: 2000)),
        ];

        for (final background in BackgroundStyle.values) {
          final theme = buildAppTheme(brightness, background);
          final name = '${brightness.name}, ${background.name}';

          testWidgets('Scrolling a long page: $name', (tester) async {
            await open(tester, theme, page);
            await scroll(tester, 300);

            final colorAt = await colorsOf(tester);
            for (final point in clock) {
              expect(
                contrast(ink, colorAt(point)),
                greaterThan(4.5),
                reason: '$point',
              );
            }
          });
        }
      }

      Future<void> expectOnlySky(WidgetTester tester) async {
        final colorAt = await colorsOf(tester);
        for (final point in clock) {
          final center = point + const Offset(0.5, 0.5);
          final sky = skyAt(AppSky.dark[Daytime.midday]!, center, 390);
          expect(colorAt(point), isCloseTo(sky), reason: '$point');
        }
      }

      testWidgets('nothing changes before the page is scrolled', (
        tester,
      ) async {
        await open(tester, buildAppTheme(.dark, .sky), [
          SizedBox(
            height: 300,
            child: ListView(children: const [SizedBox(height: 1000)]),
          ),
        ]);
        await expectOnlySky(tester);

        // A list inside of the page scrolls, not the page
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();
        await expectOnlySky(tester);
      });

      testWidgets('nothing stays when a scrolled page becomes short', (
        tester,
      ) async {
        final theme = buildAppTheme(.dark, .sky);
        await open(tester, theme, const [SizedBox(height: 2000)]);
        await scroll(tester, 300);

        await open(tester, theme, const [SizedBox(height: 100)]);
        await tester.pumpAndSettle();

        await expectOnlySky(tester);
      });

      testWidgets('buttons can still be tapped', (tester) async {
        var taps = 0;
        await open(tester, buildAppTheme(.dark, .sky), [
          FilledButton(onPressed: () => taps++, child: const Text('Top')),
          const SizedBox(height: 2000),
        ]);
        await scroll(tester, 40);

        // The upper end of the button is behind the clock now
        final button = tester.getRect(find.byType(FilledButton));
        expect(button.top, lessThan(statusBar));
        await tester.tapAt(button.topCenter + const Offset(0, 4));

        expect(taps, 1);
      });
    });
  });
}
