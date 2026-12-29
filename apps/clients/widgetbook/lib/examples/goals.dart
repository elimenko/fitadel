import 'dart:math' as math;

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/examples/example_days.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final goalsUseCases = WidgetbookComponent(
  name: 'Goals',
  useCases: [
    WidgetbookUseCase(
      name: 'Deficit in percent',
      builder: (_) => const GoalsExample(),
    ),
    WidgetbookUseCase(
      name: 'Surplus in calories',
      builder: (_) => const GoalsExample(isPercent: false, isDeficit: false),
    ),
  ],
);

/// The form for a goal, put together from the components. A goal is always
/// compared with the calories that are burned on the day.
class const GoalsExample({
  final bool isPercent = true,
  final bool isDeficit = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<GoalsExample> createState() => _GoalsExampleState();
}

class _GoalsExampleState extends State<GoalsExample> {
  late bool _isPercent = widget.isPercent;
  late bool _isDeficit = widget.isDeficit;
  int? _percent = 20;
  int? _energy = 100;
  final Map<Nutrient, int?> _targets = {.protein: 140, .fat: 65, .fibre: 30};

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
          options: const {true: 'Percent', false: 'Calories'},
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
              _example(),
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
              ResultRow(label: 'Carbs', value: 'No target', dot: colors.carbs),
            ],
          ),
        ),
        ListTile(
          contentPadding: const EdgeInsets.only(left: AppSpacing.lg),
          title: const Text('Starts'),
          subtitle: const Text('Now: 10% deficit, since 1 December'),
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

  /// What the goal means on a usual day
  Widget _example() {
    const burned = 2400;
    final change = _isPercent
        ? (burned * (_percent ?? 0) / 100).round()
        : _energy ?? 0;
    final goal = ExampleWords.english.pretty(
      math.max(0, _isDeficit ? burned - change : burned + change),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              change == 0
                  ? 'Maintain: eat as much as you burn.'
                  : 'Usual day: burn 2,400 kcal, '
                        'eat ${_isDeficit ? 'up to ' : ''}$goal.',
              style: AppTextStyles.bodyStrong,
            ),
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
