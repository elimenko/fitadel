import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Takes a whole number. Typing replaces the number that is there; a second tap
/// puts the cursor between its digits.
///
/// Only the parts that all our number fields share: they add the look and the
/// words.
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

  /// Starts typing at once
  final bool autofocus = false,
  final VoidCallback? onSubmitted,
  super.key,
}) extends StatefulWidget {
  @override
  State<NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<NumberInput> {
  late final _controller = TextEditingController(text: _text);
  final _focus = FocusNode();
  bool _wasInUse = false;

  String get _text => widget.value?.toString() ?? '';

  // `selectAllOnFocus` works only when the focus comes from a keyboard, so the
  // first tap and `autofocus` need this
  void _selectAll() => _controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: _controller.text.length,
  );

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) _selectAll();
  }

  @override
  void didUpdateWidget(NumberInput old) {
    super.didUpdateWidget(old);
    // Not after every key: "05" stays as it is while someone types
    if (int.tryParse(_controller.text) != widget.value) {
      _controller.value = TextEditingValue(
        text: _text,
        selection: .collapsed(offset: _text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = Listener(
      onPointerDown: (_) => _wasInUse = _focus.hasFocus,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        onChanged: (typed) => widget.onChanged(int.tryParse(typed)),
        onSubmitted: (_) => widget.onSubmitted?.call(),
        onTap: () => _wasInUse ? null : _selectAll(),
        autofocus: widget.autofocus,
        selectAllOnFocus: true,
        keyboardType: .number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(widget.maxDigits),
        ],
        textAlign: widget.textAlign,
        style: widget.style,
        decoration: widget.decoration,
      ),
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
