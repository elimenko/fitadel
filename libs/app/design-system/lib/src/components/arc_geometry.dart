import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// A part of a half circle, as angles from its left end: pi is the right end
typedef ArcSpan = ({double from, double to});

/// Where calories sit on the two half circles of the energy arcs
@immutable
class const ArcGeometry({
  /// How many calories fill a half circle
  required final double full,
  required final double eaten,

  /// Null before this person has set how much they burn
  required final double? burned,
  required final double? goal,

  /// The radius of the inner half circle, which shows the eaten calories
  required final double radius,
}) {
  /// The thickness of the eaten arc
  static const thickness = 14.0;

  /// A usual day fills five sixths of the arcs, so that the same number is at
  /// the same place every day. A bigger one makes the scale longer.
  static double scaleFor({
    required double usualBurn,
    required double eaten,
    required double? burned,
    required double? goal,
  }) => [usualBurn * 1.2, eaten, ?burned, ?goal].reduce(math.max);

  double angle(double energy) => math.pi * energy / full;

  /// The angle that a distance along the inner arc takes
  double _angleOf(double distance) => distance / radius;

  /// Half of the space between two parts: their round ends plus 3 pixels
  double get _halfGap => _angleOf((thickness + 3) / 2);

  /// The parts of what was eaten, for their shares of it
  List<ArcSpan> eatenParts(List<double> shares) {
    final spans = <ArcSpan>[];
    var start = 0.0;
    for (final (index, share) in shares.indexed) {
      final end = start + angle(eaten) * share;
      final from = index == 0 ? start : start + _halfGap;
      final to = index == shares.length - 1 ? end : end - _halfGap;
      // A part that is shorter than its round ends becomes a dot
      spans.add(
        from < to
            ? (from: from, to: to)
            : (from: (start + end) / 2, to: (start + end) / 2),
      );
      start = end;
    }
    return spans;
  }

  /// What is past the goal in a part, or null when nothing is
  ArcSpan? overGoal(ArcSpan part) {
    final goal = this.goal;
    if (goal == null || part.to <= angle(goal)) return null;
    return (from: math.max(part.from, angle(goal) + _angleOf(2)), to: part.to);
  }

  double get _afterEaten =>
      eaten == 0 ? 0 : angle(eaten) + _angleOf(thickness + 1.5);

  /// From eaten to burned: the deficit. Empty in a surplus.
  ArcSpan? get deficit => switch (burned) {
    final burned? when angle(burned) > _afterEaten => (
      from: _afterEaten,
      to: angle(burned),
    ),
    _ => null,
  };

  /// What stays empty after the longer of the two
  ArcSpan? get rest {
    final from = math.max(
      _afterEaten,
      deficit == null ? 0.0 : deficit!.to + _halfGap,
    );
    // Something shorter than the gap before it would look like a speck
    return math.pi - from > _halfGap ? (from: from, to: math.pi) : null;
  }
}
