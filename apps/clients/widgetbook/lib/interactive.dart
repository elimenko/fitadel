import 'package:flutter/widgets.dart';

/// Keeps the value of a component that gets it from outside, so that it can be
/// tried out in the playground
class const Interactive<T>({
  required final T initial,
  required final Widget Function(T value, ValueChanged<T> onChanged) builder,
  super.key,
}) extends StatefulWidget {
  @override
  State<Interactive<T>> createState() => _InteractiveState<T>();
}

class _InteractiveState<T> extends State<Interactive<T>> {
  late T _value = widget.initial;

  @override
  Widget build(BuildContext context) =>
      widget.builder(_value, (value) => setState(() => _value = value));
}
