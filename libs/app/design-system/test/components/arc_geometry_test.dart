import 'dart:math';

import 'package:fitadel_design_system/src/components/arc_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const radius = 132.0;

  /// A full half circle is 3000, so that 1000 is a third of it
  ArcGeometry geometry({
    double eaten = 1000,
    double? burned = 2000,
    double? goal,
  }) => ArcGeometry(
    full: 3000,
    eaten: eaten,
    burned: burned,
    goal: goal,
    radius: radius,
  );

  group('the scale', () {
    double scale({double eaten = 0, double? burned, double? goal}) =>
        ArcGeometry.scaleFor(
          usualBurn: 2400,
          eaten: eaten,
          burned: burned,
          goal: goal,
        );

    test('stays the same from day to day', () {
      expect(scale(), 2880);
      expect(scale(eaten: 1800, burned: 2650, goal: 2000), 2880);
    });

    test('grows when something would not fit', () {
      expect(scale(eaten: 3500), 3500);
      expect(scale(burned: 4000), 4000);
      expect(scale(goal: 3000), 3000);
    });
  });

  group('the eaten calories', () {
    test('are one part after the other, with 3 pixels in between', () {
      final [first, second] = geometry().eatenParts([0.5, 0.5]);

      expect(first.from, 0);
      expect(second.to, closeTo(pi / 3, 1e-9));
      // Between the middles of the round ends, which are 7 pixels each
      expect((second.from - first.to) * radius, closeTo(14 + 3, 1e-9));
    });

    test('show a tiny part as a dot in its place', () {
      final [_, tiny, _] = geometry().eatenParts([0.49, 0.02, 0.49]);

      expect(tiny.from, tiny.to);
      expect(tiny.from, closeTo(pi / 3 * 0.5, 1e-9));
    });
  });

  group('past the goal', () {
    test('is nothing up to the goal', () {
      expect(geometry(goal: 1000).overGoal((from: 0, to: pi / 3)), isNull);
      expect(geometry().overGoal((from: 0, to: pi / 3)), isNull);
    });

    test('is the end of the part that crosses the goal', () {
      final over = geometry(goal: 500).overGoal((from: 0, to: pi / 3));

      expect((over!.from - pi / 6) * radius, closeTo(2, 1e-9));
      expect(over.to, pi / 3);
    });

    test('is a whole part that starts after the goal', () {
      const part = (from: pi / 4, to: pi / 3);

      expect(geometry(goal: 500).overGoal(part), part);
    });

    test('is not a part that ends before the goal', () {
      expect(geometry(goal: 500).overGoal((from: 0, to: pi / 7)), isNull);
    });
  });

  group('the deficit', () {
    test('goes from eaten to burned', () {
      final deficit = geometry().deficit!;

      expect((deficit.from - pi / 3) * radius, closeTo(15.5, 1e-9));
      expect(deficit.to, closeTo(pi * 2 / 3, 1e-9));
    });

    test('starts at the very left when nothing was eaten', () {
      expect(geometry(eaten: 0).deficit!.from, 0);
    });

    test('is empty in a surplus and without burned calories', () {
      expect(geometry(eaten: 2500).deficit, isNull);
      expect(geometry(burned: null).deficit, isNull);
    });
  });

  group('the empty rest', () {
    test('starts after the burned calories in a deficit', () {
      final rest = geometry().rest!;

      expect(rest.from, greaterThan(pi * 2 / 3));
      expect(rest.to, pi);
    });

    test('starts after the eaten calories in a surplus', () {
      expect(geometry(eaten: 2500).rest!.from, greaterThan(pi * 2.5 / 3));
    });

    test('is left out when it would be a speck', () {
      expect(geometry(eaten: 2850).rest, isNull);
      expect(geometry(eaten: 3000).rest, isNull);
    });
  });
}
