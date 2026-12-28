import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/examples/example_days.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final goalsUseCases = WidgetbookComponent(
  name: 'Goals',
  useCases: [
    WidgetbookUseCase(
      name: 'Percent of burned',
      builder: (_) => const GoalsExample(isPercent: true),
    ),
    WidgetbookUseCase(
      name: 'Fixed number',
      builder: (_) => const GoalsExample(isPercent: false),
    ),
  ],
);

/// The form for a goal, put together from the components
class const GoalsExample({required final bool isPercent, super.key})
    extends StatefulWidget {
  @override
  State<GoalsExample> createState() => _GoalsExampleState();
}

class _GoalsExampleState extends State<GoalsExample> {
  late bool _isPercent = widget.isPercent;
  bool _isDeficit = true;
  int? _percent = 20;
  int? _energy = 400;
  int? _maintenance = 2400;
  final Map<Nutrient, int?> _targets = {.protein: 140, .fat: 65, .fibre: 30};

  static const ExampleWords _pretty = ExampleWords.english;

  /// Calories of a goal: so many more or less than the ones to start from
  int _budget(int from, int change) => from + (_isDeficit ? -change : change);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final budget = _budget(_maintenance ?? 0, _energy ?? 0);
    final protein = (_targets[Nutrient.protein] ?? 0) * 4;
    final fat = (_targets[Nutrient.fat] ?? 0) * 9;
    final carbs = budget - protein - fat;
    return AppPage(
      daytime: .midday,
      header: const PageHeader('Goals'),
      dimmed: true,
      spacing: AppSpacing.xl,
      bottomBar: AppNavigationBar(
        destinations: const [
          (icon: AppIcons.diary, label: 'Diary'),
          (icon: AppIcons.goals, label: 'Goals'),
          (icon: AppIcons.settings, label: 'Settings'),
        ],
        selected: 1,
        onSelected: (_) {},
        onAdd: () {},
        addLabel: 'Add food',
      ),
      children: [
        Segments(
          options: const {true: '% of burned', false: 'Fixed number'},
          selected: _isPercent,
          onChanged: (value) => setState(() => _isPercent = value),
        ),
        Card(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Wrap(
                  alignment: .spaceBetween,
                  crossAxisAlignment: .center,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Segments(
                      options: const {true: 'Deficit', false: 'Surplus'},
                      selected: _isDeficit,
                      onChanged: (value) => setState(() => _isDeficit = value),
                      compact: true,
                    ),
                    NumberField(
                      // Two numbers of their own, not one with two units
                      key: ValueKey(_isPercent),
                      value: _isPercent ? _percent : _energy,
                      onChanged: (value) => setState(
                        () => _isPercent ? _percent = value : _energy = value,
                      ),
                      label: _isDeficit ? 'Deficit' : 'Surplus',
                      unit: _isPercent ? '%' : 'kcal',
                      maxDigits: _isPercent ? 2 : 4,
                      large: true,
                    ),
                  ],
                ),
              ),
              const Divider(),
              if (_isPercent)
                _example()
              else ...[
                NumberRow(
                  label: 'Maintenance',
                  hint: 'Keeps your weight stable',
                  value: _maintenance,
                  onChanged: (value) => setState(() => _maintenance = value),
                  unit: 'kcal',
                ),
                const Divider(),
                ResultRow(
                  label: 'Goal for every day',
                  hint:
                      '${_energy ?? 0} ${_isDeficit ? 'below' : 'above'} '
                      'maintenance',
                  value: _pretty.pretty(budget),
                  unit: 'kcal',
                  large: true,
                ),
              ],
            ],
          ),
        ),
        Card(
          child: Column(
            children: [
              for (final nutrient in _targets.keys) ...[
                NumberRow(
                  label: _name(nutrient),
                  value: _targets[nutrient],
                  onChanged: (value) =>
                      setState(() => _targets[nutrient] = value),
                  unit: 'g',
                  dot: nutrient.colorIn(colors),
                  maxDigits: 3,
                ),
                const Divider(),
              ],
              ResultRow(
                label: 'Carbs',
                value: _isPercent
                    ? 'No target'
                    : carbs < 0
                    ? 'No room for them'
                    : '${(carbs / 4).round()} g, the rest',
                dot: colors.carbs,
              ),
              if (!_isPercent && carbs >= 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      EnergySplitBar(
                        EnergySplit(protein: protein, carbs: carbs, fat: fat),
                        height: 6,
                      ),
                      Wrap(
                        alignment: .spaceBetween,
                        spacing: AppSpacing.md,
                        children: [
                          for (final (name, energy) in [
                            ('Protein', protein),
                            ('Carbs', carbs),
                            ('Fat', fat),
                          ])
                            Text(
                              '$name ${(energy / budget * 100).round()}%',
                              style: AppTextStyles.label.copyWith(
                                color: colors.textSoft,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        ListTile(
          contentPadding: const EdgeInsets.only(left: AppSpacing.lg),
          title: const Text('Starts'),
          subtitle: const Text('Now: 2,100 kcal, since 1 December'),
          trailing: FilledButton.tonalIcon(
            onPressed: () {},
            icon: const AppIcon(AppIcons.calendar, size: 18),
            label: const Text('Today'),
          ),
        ),
        MainButton(onPressed: () {}, child: const Text('Save goal')),
      ],
    );
  }

  String _name(Nutrient nutrient) => switch (nutrient) {
    .protein => 'Protein',
    .carbs => 'Carbs',
    .fat => 'Fat',
    .fibre => 'Fibre',
  };

  /// What a percentage means on a usual day
  Widget _example() {
    final goal = _budget(2400, (2400 * (_percent ?? 0) / 100).round());
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            'Usual day: burn 2,400 kcal, eat ${_isDeficit ? 'up to ' : ''}'
            '${_pretty.pretty(goal)}.',
            style: AppTextStyles.bodyStrong,
          ),
          Text(
            'The goal follows when you change the day’s burned calories.',
            style: AppTextStyles.body.copyWith(color: context.colors.textSoft),
          ),
        ],
      ),
    );
  }
}
