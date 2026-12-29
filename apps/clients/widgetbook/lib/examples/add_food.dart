import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final addFoodUseCases = WidgetbookComponent(
  name: 'Add food',
  useCases: [
    WidgetbookUseCase(
      name: 'Usual foods',
      builder: (_) => const AddFoodExample(),
    ),
  ],
);

/// A food with its usual amount, and what that amount contains
class const _Food(
  final String name,
  final int amount, {
  required final int energy,
  required final double protein,
  required final double carbs,
  required final double fat,

  /// Often missing, for example on a packet
  required final double? fibre,
  final int step = 10,
});

const _often = [
  _Food(
    'Chicken breast, grilled',
    150,
    energy: 248,
    protein: 46.5,
    carbs: 0,
    fat: 5.4,
    fibre: 0,
  ),
  _Food(
    'Rice, cooked',
    200,
    energy: 260,
    protein: 5.4,
    carbs: 56.4,
    fat: 0.6,
    fibre: 0.8,
  ),
  _Food(
    'Buckwheat, cooked',
    180,
    energy: 198,
    protein: 7.6,
    carbs: 38.3,
    fat: 2,
    fibre: 4.9,
  ),
  _Food(
    'Olive oil',
    10,
    energy: 88,
    protein: 0,
    carbs: 0,
    fat: 10,
    fibre: 0,
    step: 1,
  ),
];

const _recent = [
  _Food(
    'Lentil soup',
    300,
    energy: 174,
    protein: 10.5,
    carbs: 25.5,
    fat: 3.3,
    fibre: 6,
  ),
  _Food(
    'Rye bread',
    40,
    energy: 90,
    protein: 2.7,
    carbs: 17,
    fat: 0.7,
    fibre: null,
  ),
];

/// The page that adds food to a meal, put together from the components. A plus
/// logs the usual amount and opens the row to change it.
class const AddFoodExample({super.key}) extends StatefulWidget {
  @override
  State<AddFoodExample> createState() => _AddFoodExampleState();
}

class _AddFoodExampleState extends State<AddFoodExample> {
  int _meal = 1;

  /// Grams of the foods that were added. Null while the field is empty.
  final Map<_Food, int?> _added = {_often.first: 150};
  _Food? _open = _often.first;

  /// How much of something is in [grams] of the food, if [usual] is in its
  /// usual amount
  int _in(_Food food, int grams, num usual) =>
      (usual / food.amount * grams).round();

  @override
  Widget build(BuildContext context) {
    final total = _added.entries.fold(
      0,
      (sum, entry) => sum + _in(entry.key, entry.value ?? 0, entry.key.energy),
    );
    final foods = _added.length == 1 ? '1 food' : '${_added.length} foods';
    return AppPage(
      daytime: .midday,
      dimmed: true,
      spacing: AppSpacing.lg,
      bottomBar: BottomBar(
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: Text(
                _added.isEmpty ? 'Nothing added yet' : '$foods, $total kcal',
              ),
            ),
            MainButton(onPressed: () {}, child: const Text('Done')),
          ],
        ),
      ),
      header: PageHeader(
        'Add food',
        leave: (icon: AppIcons.close, label: 'Close', onPressed: () {}),
      ),
      children: [
        Segments(
          options: const ['Breakfast', 'Lunch', 'Dinner', 'Snack'].asMap(),
          selected: _meal,
          onChanged: (meal) => setState(() => _meal = meal),
        ),
        Row(
          spacing: AppSpacing.xs,
          children: [
            const Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search foods',
                  prefixIcon: AppIcon(AppIcons.search),
                ),
              ),
            ),
            IconButton.outlined(
              onPressed: () {},
              tooltip: 'Scan a barcode',
              icon: const AppIcon(AppIcons.scan),
            ),
          ],
        ),
        _list('Often at lunch', _often),
        _list('Recent', _recent),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: () {},
              child: const Text('Create a food'),
            ),
            OutlinedButton(
              onPressed: () {},
              child: const Text('Just calories'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _list(String title, List<_Food> foods) => Column(
    crossAxisAlignment: .stretch,
    spacing: AppSpacing.sm,
    children: [
      SectionTitle(title),
      Card(
        child: Column(
          children: [
            for (final (index, food) in foods.indexed) ...[
              if (index > 0) const Divider(),
              _tile(food),
            ],
          ],
        ),
      ),
    ],
  );

  Widget _tile(_Food food) {
    final isAdded = _added.containsKey(food);
    final isOpen = isAdded && food == _open;
    final grams = isAdded ? _added[food] ?? 0 : food.amount;
    final energy = '${_in(food, grams, food.energy)} kcal';
    return QuickAddTile(
      title: food.name,
      // While the row is open, the amount is in its field
      detail: isOpen ? energy : '$grams g, $energy',
      isAdded: isAdded,
      onPressed: () => setState(() {
        if (!isAdded) _added[food] = food.amount;
        _open = isOpen ? null : food;
      }),
      actionLabel: isAdded
          ? 'Change the amount of ${food.name}'
          : 'Add ${food.name}, ${food.amount} g',
      onTap: () {},
      nutrients: isOpen ? _nutrients(food, grams) : null,
      editor: isOpen ? _editor(food) : null,
    );
  }

  NutrientAmounts _nutrients(_Food food, int grams) => NutrientAmounts([
    for (final (nutrient, label, usual) in [
      (Nutrient.protein, 'Protein', food.protein),
      (Nutrient.carbs, 'Carbs', food.carbs),
      (Nutrient.fat, 'Fat', food.fat),
      (Nutrient.fibre, 'Fibre', food.fibre),
    ])
      NutrientAmount(
        nutrient: nutrient,
        label: label,
        amount: usual == null ? null : '${_in(food, grams, usual)}',
        unit: 'g',
        unknownLabel: 'not known',
      ),
  ]);

  Widget _editor(_Food food) => Wrap(
    alignment: .spaceBetween,
    crossAxisAlignment: .center,
    children: [
      AmountStepper(
        value: _added[food],
        onChanged: (grams) => setState(() => _added[food] = grams),
        step: food.step,
        label: 'Amount of ${food.name}',
        unit: 'g',
        lessLabel: '${food.step} g less',
        moreLabel: '${food.step} g more',
      ),
      TextButton(
        onPressed: () => setState(() => _added.remove(food)),
        child: const Text('Remove'),
      ),
    ],
  );
}
