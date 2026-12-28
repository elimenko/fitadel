import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'support/picture_comparator.dart';

void main() {
  /// A grey picture of 10 x 10 pixels, with some of them [changed] by a number
  Pixels picture({
    int width = 10,
    Map<(int, int), int> changed = const {},
    int all = 0,
  }) => (
    width: width,
    height: 10,
    rgba: Uint8List.fromList([
      for (var y = 0; y < 10; y++)
        for (var x = 0; x < width; x++)
          for (var channel = 0; channel < 4; channel++)
            100 + all + (changed[(x, y)] ?? 0),
    ]),
  );

  test('equal pictures look the same', () {
    expect(lookTheSame(picture(), picture()), isTrue);
  });

  test('a few changed pixels at the edge of a letter are ignored', () {
    final edge = picture(changed: {(4, 4): 60, (5, 4): 45, (4, 5): 30});

    expect(lookTheSame(picture(), edge), isTrue);
  });

  test('a small shape in another place is a difference', () {
    final shape = picture(changed: {for (var y = 4; y < 8; y++) (5, y): 100});

    expect(lookTheSame(picture(), shape), isFalse);
  });

  test('a slightly different colour is a difference', () {
    expect(lookTheSame(picture(), picture(all: 3)), isFalse);
  });

  test('a change in the last row and column is a difference', () {
    final corner = picture(changed: {(8, 9): 100, (9, 9): 100});

    expect(lookTheSame(picture(), corner), isFalse);
  });

  test('another size is a difference', () {
    expect(lookTheSame(picture(), picture(width: 9)), isFalse);
  });
}
