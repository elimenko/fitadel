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

    test('is never empty, so that nothing divides by zero', () {
      final scale = ArcGeometry.scaleFor(
        usualBurn: 0,
        eaten: 0,
        burned: 0,
        goal: null,
      );
      expect(scale, greaterThan(0));
    });

    test('grows when something would not fit', () {
      expect(scale(eaten: 3500), 3500);
      expect(scale(burned: 4000), 4000);
    });

    test('has room for the mark of a goal above the usual day', () {
      expect(scale(burned: 3000, goal: 3100), closeTo(3410, 1e-9));
    });
  });

  group('the eaten calories', () {
    double length(ArcSpan span) => (span.to - span.from) * radius;

    test('fill the arc with its round ends, 7 pixels each', () {
      final parts = geometry().eatenParts([0.5, 0.3, 0.2]);

      expect(parts.first.from * radius, closeTo(-7, 1e-9));
      expect((parts.last.to - pi / 3) * radius, closeTo(7, 1e-9));
    });

    test('have the length of their shares and 3 pixels in between', () {
      final [first, second] = geometry().eatenParts([0.75, 0.25]);

      expect(length(first), closeTo(3 * length(second), 1e-9));
      expect((second.from - first.to) * radius, closeTo(3, 1e-9));
    });

    test('all show in a small amount, and never overlap', () {
      final parts = geometry(eaten: 5).eatenParts([0.3, 0.5, 0.2]);

      final whole = (parts.last.to - parts.first.from) * radius;
      final coloured = [for (final part in parts) length(part)];
      expect(coloured, everyElement(greaterThan(2)));
      expect(coloured.reduce((a, b) => a + b), greaterThan(whole * 0.75));
      for (var i = 1; i < parts.length; i++) {
        expect(parts[i].from, greaterThan(parts[i - 1].to));
      }
    });
  });

  group('past the goal', () {
    test('is nothing up to the goal', () {
      final [part] = geometry().eatenParts([1]);

      expect(geometry(goal: 1000).overGoal(part), isNull);
      expect(geometry().overGoal(part), isNull);
    });

    test('is the end of the part that crosses the goal', () {
      final [part] = geometry().eatenParts([1]);
      final over = geometry(goal: 500).overGoal(part)!;

      expect((over.from - pi / 6) * radius, closeTo(2, 1e-9));
      expect(over.to, closeTo(pi / 3, 1e-9));
    });

    test('is a whole part that starts after the goal, but its round ends', () {
      const part = (from: pi / 4, to: pi / 3);
      final over = geometry(goal: 500).overGoal(part)!;

      expect((over.from - part.from) * radius, closeTo(7, 1e-9));
      expect((part.to - over.to) * radius, closeTo(7, 1e-9));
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
