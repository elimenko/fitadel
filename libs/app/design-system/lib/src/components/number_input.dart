import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Takes a whole number. Only the parts that all our number fields share: they
/// add the look and the words.
class const NumberInput({
  /// Null while the field is empty
  required final int? value,
  required final ValueChanged<int?> onChanged,

  /// What the number is, for screen readers
  required final String label,
  required final int maxDigits,
  required final TextStyle style,
  final TextAlign textAlign = .end,
  final TextScaler? textScaler,
  final InputDecoration decoration = const InputDecoration(),

  /// Starts typing at once, over the number that is there
  final bool autofocus = false,
  final VoidCallback? onSubmitted,
  super.key,
}) extends StatefulWidget {
  @override
  State<NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<NumberInput> {
  late final _controller = TextEditingController(text: _text);

  String get _text => widget.value?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.length,
      );
    }
  }

  @override
  void didUpdateWidget(NumberInput old) {
    super.didUpdateWidget(old);
    // Not after every key: "05" stays as it is while someone types
    if (int.tryParse(_controller.text) != widget.value) {
      _controller.text = _text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _controller,
      onChanged: (typed) => widget.onChanged(int.tryParse(typed)),
      onSubmitted: (_) => widget.onSubmitted?.call(),
      autofocus: widget.autofocus,
      keyboardType: .number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(widget.maxDigits),
      ],
      textAlign: widget.textAlign,
      style: widget.style,
      decoration: widget.decoration,
    );
    return Semantics(
      label: widget.label,
      child: switch (widget.textScaler) {
        null => field,
        final scaler => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: field,
        ),
      },
    );
  }
}
