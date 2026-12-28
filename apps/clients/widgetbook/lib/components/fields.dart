import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/interactive.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final fieldUseCases = WidgetbookComponent(
  name: 'Fields',
  useCases: [
    WidgetbookUseCase(
      name: 'Text',
      builder: (_) => const StateSheet({
        'TextField, for a search': TextField(
          decoration: InputDecoration(
            hintText: 'Search foods',
            prefixIcon: AppIcon(AppIcons.search),
          ),
        ),
      }),
    ),
    WidgetbookUseCase(
      name: 'Numbers',
      builder: (context) {
        final colors = context.colors;
        return StateSheet({
          'NumberField': Align(
            alignment: .centerLeft,
            child: Interactive<int?>(
              initial: 1800,
              builder: (value, onChanged) => NumberField(
                value: value,
                onChanged: onChanged,
                label: 'Goal',
                unit: 'kcal',
              ),
            ),
          ),
          'Large, for the number a form is about': Align(
            alignment: .centerLeft,
            child: Interactive<int?>(
              initial: 20,
              builder: (value, onChanged) => NumberField(
                value: value,
                onChanged: onChanged,
                label: 'Deficit',
                unit: '%',
                maxDigits: 2,
                large: true,
              ),
            ),
          ),
          'NumberRow and ResultRow, in a card': Card(
            child: Column(
              children: [
                _row('Maintenance', 2400, 'kcal', hint: 'Keeps your weight'),
                const Divider(),
                const ResultRow(
                  label: 'Goal for every day',
                  hint: '400 below maintenance',
                  value: '2,000',
                  unit: 'kcal',
                  large: true,
                ),
                const Divider(),
                _row('Protein', 140, 'g', dot: colors.protein),
                const Divider(),
                _row('Fibre', null, 'g', dot: colors.fibre),
                const Divider(),
                ResultRow(
                  label: 'Carbs',
                  value: '214 g, the rest',
                  dot: colors.carbs,
                ),
                const Divider(),
                _row(
                  'Калорий для поддержания веса',
                  2400,
                  'ккал',
                  hint: 'Столько вы сжигаете в обычный день',
                ),
              ],
            ),
          ),
        });
      },
    ),
    WidgetbookUseCase(
      name: 'Stepper',
      builder: (_) => StateSheet({
        'AmountStepper': Align(
          alignment: .centerLeft,
          child: Interactive<int?>(
            initial: 150,
            builder: (value, onChanged) => AmountStepper(
              value: value,
              onChanged: onChanged,
              step: 10,
              label: 'Amount of rice',
              unit: 'g',
              lessLabel: '10 g less',
              moreLabel: '10 g more',
            ),
          ),
        ),
        'At its smallest': Align(
          alignment: .centerLeft,
          child: Interactive<int?>(
            initial: 10,
            builder: (value, onChanged) => AmountStepper(
              value: value,
              onChanged: onChanged,
              step: 10,
              label: 'Amount of rice',
              unit: 'g',
              lessLabel: '10 g less',
              moreLabel: '10 g more',
            ),
          ),
        ),
      }),
    ),
  ],
);

Widget _row(
  String label,
  int? value,
  String unit, {
  String? hint,
  Color? dot,
}) => Interactive<int?>(
  initial: value,
  builder: (value, onChanged) => NumberRow(
    label: label,
    value: value,
    onChanged: onChanged,
    unit: unit,
    hint: hint,
    dot: dot,
  ),
);
