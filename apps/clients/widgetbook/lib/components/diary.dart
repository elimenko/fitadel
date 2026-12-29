import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/interactive.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final weekUseCases = WidgetbookComponent(
  name: 'Week',
  useCases: [
    WidgetbookUseCase(
      name: 'States',
      builder: (_) => StateSheet({
        'Today is chosen': _week(today: 6, selected: 6),
        'An earlier day is chosen, with days to come': _week(
          today: 3,
          selected: 1,
        ),
      }),
    ),
  ],
);

Widget _week({required int today, required int selected}) => Interactive(
  initial: selected,
  builder: (selected, onChanged) => WeekStrip(
    days: [
      for (final (index, name) in const [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ].indexed)
        WeekDay(
          letter: name[0],
          date: '${21 + index}',
          label: '$name ${21 + index} December',
          isToday: index == today,
          state: index > today
              ? .ahead
              : index == 2
              ? .missed
              : .logged,
        ),
    ],
    selected: selected,
    onSelected: onChanged,
  ),
);

final mealUseCases = WidgetbookComponent(
  name: 'Meals',
  useCases: [
    WidgetbookUseCase(
      name: 'Card',
      builder: (_) => StateSheet({
        'Empty': MealCard(
          icon: AppIcons.dinner,
          title: 'Dinner',
          onAdd: () {},
          addLabel: 'Add to dinner',
        ),
        'Empty, with suggestions': MealCard(
          icon: AppIcons.breakfast,
          title: 'Breakfast',
          onAdd: () {},
          addLabel: 'Add to breakfast',
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                const SectionTitle('Your usual breakfast, one tap to log'),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final food in ['Oatmeal 60 g', 'Banana 120 g'])
                      OutlinedButton(onPressed: () {}, child: Text(food)),
                  ],
                ),
                FilledButton.tonal(
                  onPressed: () {},
                  child: const Text('Copy yesterday’s breakfast'),
                ),
              ],
            ),
          ),
        ),
        'With foods': MealCard(
          icon: AppIcons.breakfast,
          title: 'Завтрак',
          energy: '429 ккал',
          split: const EnergySplit(protein: 64, carbs: 280, fat: 72),
          onAdd: () {},
          addLabel: 'Добавить: завтрак',
          foods: [
            for (final (name, amount, energy) in [
              (
                'Сырники из творога со сметаной и вишнёвым вареньем',
                '150 г',
                '322',
              ),
              ('Банан', '120 г', '107'),
            ])
              ListTile(
                title: Text(name),
                subtitle: Text(amount),
                trailing: Text(energy),
                onTap: () {},
              ),
          ],
        ),
      }),
    ),
    WidgetbookUseCase(
      name: 'Adding a food',
      builder: (_) => StateSheet({
        'QuickAddTile, in a card': Card(
          child: Column(
            children: [
              QuickAddTile(
                title: 'Rice, cooked',
                detail: '200 g, 260 kcal',
                isAdded: false,
                onPressed: () {},
                actionLabel: 'Add rice, 200 g',
                onTap: () {},
              ),
              const Divider(),
              Interactive<int?>(
                initial: 150,
                builder: (value, onChanged) {
                  final grams = value ?? 0;
                  return QuickAddTile(
                    title: 'Chicken breast, grilled',
                    detail: '${(1.65 * grams).round()} kcal',
                    isAdded: true,
                    onPressed: () {},
                    actionLabel: 'Close the amount of chicken breast',
                    onTap: () {},
                    nutrients: NutrientAmounts([
                      for (final (nutrient, label, perGram) in const [
                        (Nutrient.protein, 'Protein', 0.31),
                        (Nutrient.carbs, 'Carbs', 0),
                        (Nutrient.fat, 'Fat', 0.036),
                        (Nutrient.fibre, 'Fibre', 0),
                      ])
                        NutrientAmount(
                          nutrient: nutrient,
                          label: label,
                          amount: '${(perGram * grams).round()}',
                          unit: 'g',
                          unknownLabel: 'not known',
                        ),
                    ]),
                    editor: Wrap(
                      alignment: .spaceBetween,
                      crossAxisAlignment: .center,
                      children: [
                        AmountStepper(
                          value: value,
                          onChanged: onChanged,
                          step: 10,
                          label: 'Amount of chicken breast',
                          unit: 'g',
                          lessLabel: '10 g less',
                          moreLabel: '10 g more',
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      }),
    ),
  ],
);
