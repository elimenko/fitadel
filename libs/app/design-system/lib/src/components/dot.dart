import 'package:flutter/widgets.dart';

/// A coloured dot that says what the words or the number next to it belong to
class const Dot(final Color color, {super.key}) extends StatelessWidget {
  static const size = 10.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const CircleBorder()),
    child: const SizedBox.square(dimension: size),
  );
}
