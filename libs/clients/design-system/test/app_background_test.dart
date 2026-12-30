import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/colors_of.dart';
import 'support/sky_at.dart';

void main() {
  const page = Size(390, 860);

  /// Draws a background and returns the colour of any point of it
  Future<Color Function(Offset)> draw(
    WidgetTester tester,
    ThemeData theme, {
    Daytime daytime = .midday,
    bool dimmed = false,
  }) async {
    tester.view
      ..physicalSize = page
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Theme(
        data: theme,
        child: RepaintBoundary(
          child: AppBackground(
            daytime: daytime,
            dimmed: dimmed,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    return await colorsOf(tester);
  }

  final points = [
    for (var y = 5.0; y < page.height; y += 95)
      for (final x in [5.0, 195.0, 385.0]) Offset(x, y),
  ];

  // The contrast test measures text on these colours, so they have to be real
  for (final (name, brightness, skies) in [
    ('dark', Brightness.dark, AppSky.dark),
    ('light', Brightness.light, AppSky.light),
  ]) {
    for (final daytime in Daytime.values) {
      testWidgets('paints the $name ${daytime.name} sky', (tester) async {
        final colorAt = await draw(
          tester,
          buildAppTheme(brightness, .sky),
          daytime: daytime,
        );

        for (final point in points) {
          // The middle of the pixel
          final center = point + const Offset(0.5, 0.5);
          final expected = skyAt(skies[daytime]!, center, page.width);
          expect(colorAt(point), isCloseTo(expected), reason: '$point');
        }
      });
    }
  }

  testWidgets('lays a veil over a dimmed sky', (tester) async {
    final colorAt = await draw(
      tester,
      buildAppTheme(.dark, .sky),
      dimmed: true,
    );

    const point = Offset(320, 40);
    final sky = skyAt(AppSky.dark[Daytime.midday]!, point, page.width);
    expect(
      colorAt(point),
      isCloseTo(Color.alphaBlend(AppColors.dark.veil, sky)),
    );
  });

  testWidgets('is a single colour when plain', (tester) async {
    final colorAt = await draw(tester, buildAppTheme(.light, .plain));

    for (final point in points) {
      expect(colorAt(point), isCloseTo(AppColors.lightPlain.background));
    }
  });
}
