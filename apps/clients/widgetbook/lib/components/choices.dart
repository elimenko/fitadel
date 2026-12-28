import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/interactive.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final choiceUseCases = WidgetbookComponent(
  name: 'Segments',
  useCases: [
    WidgetbookUseCase(
      name: 'All sizes',
      builder: (_) => StateSheet({
        'Two options': _choice(['% of burned', 'Fixed number'], 0),
        'Four options': _choice(['Breakfast', 'Lunch', 'Dinner', 'Snack'], 1),
        'Four options in Russian': _choice([
          'Завтрак',
          'Обед',
          'Ужин',
          'Перекус',
        ], 3),
        'Compact': Align(
          alignment: .centerLeft,
          child: _choice(['Deficit', 'Surplus'], 0, compact: true),
        ),
      }),
    ),
  ],
);

Widget _choice(List<String> options, int selected, {bool compact = false}) =>
    Interactive(
      initial: selected,
      builder: (value, onChanged) => Segments(
        options: options.asMap(),
        selected: value,
        onChanged: onChanged,
        compact: compact,
      ),
    );
