import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/interactive.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

const _split = EnergySplit(protein: 272, carbs: 500, fat: 225);

final arcUseCases = WidgetbookComponent(
  name: 'Energy arcs',
  useCases: [
    WidgetbookUseCase(
      name: 'States',
      builder: (_) => StateSheet({
        'A usual day: the red line is thin': EnergyArcs(
          eaten: 1025,
          split: _split,
          burned: 2400,
          isUsualBurn: true,
          usualBurn: 2400,
          goal: (energy: 1920, label: 'Goal −20%'),
          action: (
            label: '1,375 kcal deficit, 57%. Change burned calories',
            onTap: () {},
          ),
          child: const ArcsNumber(value: '1,375', label: 'kcal deficit, 57%'),
        ),
        'After a coffee with milk': EnergyArcs(
          eaten: 60,
          split: const EnergySplit(protein: 14, carbs: 20, fat: 26),
          burned: 2400,
          isUsualBurn: true,
          usualBurn: 2400,
          goal: (energy: 1920, label: 'Goal −20%'),
          action: (
            label: '2,340 kcal deficit, 98%. Change burned calories',
            onTap: () {},
          ),
          child: const ArcsNumber(value: '2,340', label: 'kcal deficit, 98%'),
        ),
        'Typed for this day, over the goal': EnergyArcs(
          eaten: 1959,
          split: const EnergySplit(protein: 520, carbs: 760, fat: 639),
          burned: 2120,
          isUsualBurn: false,
          usualBurn: 2400,
          goal: (energy: 1696, label: 'Goal −20%'),
          action: (
            label: '161 kcal deficit, 8%. Change burned calories',
            onTap: () {},
          ),
          child: const ArcsNumber(value: '161', label: 'kcal deficit, 8%'),
        ),
        'In a surplus, with foods without nutrients': EnergyArcs(
          eaten: 2744,
          split: const EnergySplit(
            protein: 508,
            carbs: 1056,
            fat: 648,
            unknown: 500,
          ),
          burned: 2120,
          isUsualBurn: false,
          usualBurn: 2400,
          goal: (energy: 1720, label: 'Goal −400'),
          action: (
            label: '624 kcal surplus. Change burned calories',
            onTap: () {},
          ),
          child: const ArcsNumber(value: '624', label: 'kcal surplus'),
        ),
        'Nothing eaten yet, a goal above the burned calories': EnergyArcs(
          eaten: 0,
          split: const EnergySplit(),
          burned: 2400,
          isUsualBurn: true,
          usualBurn: 2400,
          goal: (energy: 2760, label: 'Цель +15%'),
          action: (
            label: '2 400 ккал дефицита. Изменить сожжённые калории',
            onTap: () {},
          ),
          child: const ArcsNumber(value: '2 400', label: 'ккал дефицита'),
        ),
        'Before the first burned number': EnergyArcs(
          eaten: 1025,
          split: _split,
          burned: null,
          isUsualBurn: true,
          action: (label: 'Add burned calories', onTap: () {}),
          child: const ArcsPrompt(
            title: 'Add burned calories',
            text: 'to see your deficit and goal',
          ),
        ),
      }),
    ),
    WidgetbookUseCase(
      name: 'Typing the burned calories',
      builder: (_) => StateSheet({
        'ArcsField': Interactive<int?>(
          initial: 2650,
          builder: (burned, onChanged) => EnergyArcs(
            eaten: 1025,
            split: _split,
            burned: burned,
            isUsualBurn: false,
            usualBurn: 2400,
            goal: burned == null
                ? null
                : (energy: (burned * 0.8).round(), label: 'Goal −20%'),
            child: ArcsField(
              label: 'Burned today',
              value: burned,
              onChanged: onChanged,
              caption: 'whole day, including at rest',
            ),
          ),
        ),
      }),
    ),
  ],
);

final figureUseCases = WidgetbookComponent(
  name: 'Energy figures',
  useCases: [
    WidgetbookUseCase(
      name: 'States',
      builder: (_) => StateSheet({
        'A usual day': EnergyFigures([
          const EnergyFigure(label: 'Eaten', value: '1,025', mark: .eaten),
          const EnergyFigure(label: 'Left to eat', value: '895'),
          EnergyFigure(
            label: 'Usual burn',
            value: '2,400',
            mark: .usualBurn,
            action: (
              label: 'Usual burn: 2,400 kcal. Change burned calories',
              onTap: () {},
            ),
          ),
        ]),
        'Typed for this day, over the goal': EnergyFigures([
          const EnergyFigure(label: 'Eaten', value: '1,959', mark: .eaten),
          const EnergyFigure(label: 'Over by', value: '263', mark: .overGoal),
          EnergyFigure(
            label: 'Burned, 21:05',
            value: '2,120',
            mark: .burned,
            action: (
              label: 'Burned: 2,120 kcal, entered at 21:05. Change it',
              onTap: () {},
            ),
          ),
        ]),
        'No goal yet, in Russian': EnergyFigures([
          const EnergyFigure(label: 'Съедено', value: '1 025', mark: .eaten),
          EnergyFigure(
            label: 'Цель',
            value: 'Задать',
            action: (label: 'Задать цель', onTap: () {}),
            actionIcon: AppIcons.next,
          ),
          EnergyFigure(
            label: 'Обычный день',
            value: '2 400',
            mark: .usualBurn,
            action: (label: 'Изменить сожжённые калории', onTap: () {}),
          ),
        ]),
      }),
    ),
  ],
);

final nutrientUseCases = WidgetbookComponent(
  name: 'Nutrients',
  useCases: [
    WidgetbookUseCase(
      name: 'Bars',
      builder: (_) => const StateSheet({
        'With targets, except for carbs': NutrientBars([
          NutrientBar(
            nutrient: .protein,
            label: 'Protein',
            amount: 68,
            target: 140,
            unit: 'g',
          ),
          NutrientBar(nutrient: .carbs, label: 'Carbs', amount: 125, unit: 'g'),
          NutrientBar(
            nutrient: .fat,
            label: 'Fat',
            amount: 25,
            target: 65,
            unit: 'g',
          ),
          NutrientBar(
            nutrient: .fibre,
            label: 'Fibre',
            amount: 10,
            target: 30,
            unit: 'g',
          ),
        ]),
        'Nothing yet, over the target, foods without details': NutrientBars([
          NutrientBar(
            nutrient: .protein,
            label: 'Белки',
            amount: 0,
            target: 140,
            unit: 'г',
          ),
          NutrientBar(
            nutrient: .carbs,
            label: 'Углеводы',
            amount: 70,
            unit: 'г',
            isIncomplete: true,
          ),
          NutrientBar(
            nutrient: .fat,
            label: 'Жиры',
            amount: 71,
            target: 65,
            unit: 'г',
            isIncomplete: true,
          ),
          NutrientBar(
            nutrient: .fibre,
            label: 'Клетчатка',
            amount: 52,
            target: 30,
            unit: 'г',
          ),
        ]),
        'EnergySplitBar': EnergySplitBar(_split),
      }),
    ),
    WidgetbookUseCase(
      name: 'Amounts in a food',
      builder: (_) => StateSheet({
        'All known': _amounts(
          ['Protein', 'Carbs', 'Fat', 'Fibre'],
          ['47', '0', '5', '0'],
          'g',
        ),
        'Large amounts, one not known': _amounts(
          ['Белки', 'Углеводы', 'Жиры', 'Клетчатка'],
          ['104', '318', '120', null],
          'г',
        ),
      }),
    ),
  ],
);

Widget _amounts(List<String> labels, List<String?> amounts, String unit) =>
    Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: NutrientAmounts([
          for (final (index, nutrient) in Nutrient.values.indexed)
            NutrientAmount(
              nutrient: nutrient,
              label: labels[index],
              amount: amounts[index],
              unit: unit,
              unknownLabel: 'not known',
            ),
        ]),
      ),
    );
