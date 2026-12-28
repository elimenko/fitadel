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

typedef _Food = ({String name, int amount, int energy, int step});

const List<_Food> _often = [
  (name: 'Chicken breast, grilled', amount: 150, energy: 248, step: 10),
  (name: 'Rice, cooked', amount: 200, energy: 260, step: 10),
  (name: 'Buckwheat, cooked', amount: 180, energy: 198, step: 10),
  (name: 'Olive oil', amount: 10, energy: 88, step: 1),
];

const List<_Food> _recent = [
  (name: 'Lentil soup', amount: 300, energy: 174, step: 10),
  (name: 'Rye bread', amount: 40, energy: 90, step: 10),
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

  int _energy(_Food food, int grams) =>
      (food.energy / food.amount * grams).round();

  @override
  Widget build(BuildContext context) {
    final total = _added.entries.fold(
      0,
      (sum, entry) => sum + _energy(entry.key, entry.value ?? 0),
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
    final energy = '${_energy(food, grams)} kcal';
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
      editor: isOpen ? _editor(food) : null,
    );
  }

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
