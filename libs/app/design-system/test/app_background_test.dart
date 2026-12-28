import 'dart:ui' as ui;

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage();
      return await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    });
    Color colorAt(Offset point) {
      final pixel = point.dy.toInt() * page.width.toInt() + point.dx.toInt();
      return Color.fromARGB(
        bytes!.getUint8(pixel * 4 + 3),
        bytes.getUint8(pixel * 4),
        bytes.getUint8(pixel * 4 + 1),
        bytes.getUint8(pixel * 4 + 2),
      );
    }

    return colorAt;
  }

  Matcher closeTo(Color color) => isA<Color>().having(
    (actual) => [
      (actual.r - color.r).abs(),
      (actual.g - color.g).abs(),
      (actual.b - color.b).abs(),
    ],
    'difference from $color',
    everyElement(lessThan(2 / 255)),
  );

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
          expect(colorAt(point), closeTo(expected), reason: '$point');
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
    expect(colorAt(point), closeTo(Color.alphaBlend(AppColors.dark.veil, sky)));
  });

  testWidgets('is a single colour when plain', (tester) async {
    final colorAt = await draw(tester, buildAppTheme(.light, .plain));

    for (final point in points) {
      expect(colorAt(point), closeTo(AppColors.lightPlain.background));
    }
  });
}
