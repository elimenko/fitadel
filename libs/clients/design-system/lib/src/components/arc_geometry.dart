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

  /// Between two parts of the eaten arc
  static const _gap = 3.0;

  /// A usual day fills five sixths of the arcs, so that the same number is at
  /// the same place every day. A bigger one makes the scale longer, with some
  /// room after the goal: at the very end, its mark would lie flat.
  static double scaleFor({
    required double usualBurn,
    required double eaten,
    required double? burned,
    required double? goal,
  }) => [
    1.0,
    usualBurn * 1.2,
    eaten,
    ?burned,
    if (goal != null) goal * 1.1,
  ].reduce(math.max);

  double angle(double energy) => math.pi * energy / full;

  /// The angle that a distance along the inner arc takes
  double _angleOf(double distance) => distance / radius;

  /// How far the round end of the eaten arc reaches past its calories
  double get _roundEnd => _angleOf(thickness / 2);

  /// The parts of what was eaten, for their shares of it. They divide the arc
  /// with its round ends, so that even a cup of coffee shows what is in it.
  List<ArcSpan> eatenParts(List<double> shares) {
    final length = angle(eaten) + 2 * _roundEnd;
    // On a short arc, the gaps take no more than a quarter of it
    final gap = math.min(_angleOf(_gap), length / 4 / shares.length);
    final coloured = length - gap * (shares.length - 1);
    final spans = <ArcSpan>[];
    var from = -_roundEnd;
    for (final share in shares) {
      final to = from + coloured * share;
      spans.add((from: from, to: to));
      from = to + gap;
    }
    return spans;
  }

  /// What is past the goal in a part, without its round ends, or null when
  /// nothing is
  ArcSpan? overGoal(ArcSpan part) {
    final goal = this.goal;
    if (goal == null) return null;
    final from = math.max(part.from + _roundEnd, angle(goal) + _angleOf(2));
    final to = part.to - _roundEnd;
    return from < to ? (from: from, to: to) : null;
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
    final gap = _angleOf(8.5);
    final from = math.max(
      _afterEaten,
      deficit == null ? 0.0 : deficit!.to + gap,
    );
    // Something shorter than the gap before it would look like a speck
    return math.pi - from > gap ? (from: from, to: math.pi) : null;
  }
}
