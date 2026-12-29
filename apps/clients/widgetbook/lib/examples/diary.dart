import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/examples/example_days.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final diaryUseCases = WidgetbookComponent(
  name: 'Diary',
  useCases: [
    WidgetbookUseCase(
      name: 'Usual day',
      builder: (_) => const DiaryExample(usualDay),
    ),
    WidgetbookUseCase(
      name: 'Over the goal',
      builder: (_) => const DiaryExample(overTheGoal, burned: 2120),
    ),
    WidgetbookUseCase(
      name: 'Gaining weight',
      builder: (_) => const DiaryExample(
        dayOfGainingWeight,
        goal: gainingWeight,
        burned: 3000,
      ),
    ),
    WidgetbookUseCase(
      name: 'Changing the burned calories',
      builder: (_) =>
          const DiaryExample(usualDay, burned: 2650, isTyping: true),
    ),
    WidgetbookUseCase(
      name: 'First day',
      builder: (_) => const DiaryExample(firstDay, usualBurn: null),
    ),
    WidgetbookUseCase(
      name: 'In Russian',
      builder: (_) => const DiaryExample(usualDayInRussian, words: .russian),
    ),
  ],
);

/// The diary, put together from the components. A tap on the arcs changes the
/// burned calories, and the goal follows.
class const DiaryExample(
  final ExampleDay day, {
  final ExampleGoal goal = losingWeight,
  final int? usualBurn = 2400,

  /// The number typed for this day only
  final int? burned,
  final bool isTyping = false,
  final ExampleWords words = .english,
  super.key,
}) extends StatefulWidget {
  @override
  State<DiaryExample> createState() => _DiaryExampleState();
}

class _DiaryExampleState extends State<DiaryExample> {
  late int? _usualBurn = widget.usualBurn;
  late int? _burnedToday = widget.burned;
  late bool _isTyping = widget.isTyping;
  late int? _typed = widget.burned;
  bool _forEveryDay = false;

  ExampleWords get _words => widget.words;

  ExampleDay get _day => widget.day;

  ExampleGoal get _goal => widget.goal;

  void _startTyping() => setState(() {
    _isTyping = true;
    _forEveryDay = _usualBurn == null;
    _typed = _burnedToday ?? _usualBurn;
  });

  void _save() => setState(() {
    _isTyping = false;
    if (_forEveryDay) _usualBurn = _typed;
    _burnedToday = _forEveryDay ? null : _typed;
  });

  @override
  Widget build(BuildContext context) {
    final burned = _isTyping ? _typed : _burnedToday ?? _usualBurn;
    final goal = burned == null ? null : _goal.on(burned);
    return AppPage(
      daytime: _day.daytime,
      bottomBar: AppNavigationBar(
        destinations: [
          (icon: AppIcons.diary, label: _words.diary),
          (icon: AppIcons.goals, label: _words.goals),
          (icon: AppIcons.settings, label: _words.settings),
        ],
        selected: 0,
        onSelected: (_) {},
        onAdd: () {},
        addLabel: _words.addFood,
      ),
      header: PageHeader(
        _words.today,
        subtitle: _words.date,
        action: (
          icon: AppIcons.calendar,
          label: _words.openCalendar,
          onPressed: () {},
        ),
      ),
      children: [
        WeekStrip(
          days: [
            for (final (index, letter) in _words.week.indexed)
              WeekDay(
                letter: letter,
                date: '${21 + index}',
                label: '${21 + index}',
                state: index == 3 ? .missed : .logged,
                isToday: index == 6,
              ),
          ],
          selected: 6,
          onSelected: (_) {},
        ),
        Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.lg,
          children: [
            _arcs(burned, goal),
            if (_isTyping) _typingButtons() else _figures(burned, goal),
          ],
        ),
        NutrientBars([
          for (final (nutrient, label, amount, target) in [
            (Nutrient.protein, _words.protein, _day.protein, _goal.protein),
            (Nutrient.carbs, _words.carbs, _day.carbs, null),
            (Nutrient.fat, _words.fat, _day.fat, _goal.fat),
            (Nutrient.fibre, _words.fibre, _day.fibre, _goal.fibre),
          ])
            NutrientBar(
              nutrient: nutrient,
              label: label,
              amount: amount,
              target: target,
              unit: _words.grams,
            ),
        ]),
        Column(
          spacing: AppSpacing.md,
          children: [
            for (final meal in _day.meals)
              MealCard(
                icon: meal.icon,
                title: meal.name,
                energy: meal.foods.isEmpty
                    ? null
                    : '${meal.energy} ${_words.kcal}',
                split: meal.split,
                onAdd: () {},
                addLabel: '${_words.addTo} ${meal.name}',
                foods: [
                  for (final (name, amount, energy) in meal.foods)
                    ListTile(
                      title: Text(name),
                      subtitle: Text(amount),
                      trailing: Text('$energy'),
                      onTap: () {},
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _arcs(int? burned, int? goal) {
    final balance = burned == null ? null : burned - _day.eaten;
    final result = balance == null
        ? _words.wholeDay
        : [
            if (balance < 0) _words.surplus else _words.deficit,
            // Like the goal, to compare them
            if (_goal.isPercent) '${(balance.abs() / burned! * 100).round()}%',
          ].join(', ');
    return EnergyArcs(
      eaten: _day.eaten,
      split: EnergySplit(
        protein: _day.protein * 4,
        carbs: _day.carbs * 4,
        fat: _day.fat * 9,
      ),
      burned: burned,
      isUsualBurn: _isTyping ? _forEveryDay : _burnedToday == null,
      usualBurn: _usualBurn ?? 2000,
      goal: goal == null
          ? null
          : (energy: goal, label: '${_words.goal} ${_goal.label}'),
      action: _isTyping
          ? null
          : (
              label: balance == null
                  ? _words.addBurned
                  : '${balance.abs()} $result. ${_words.changeBurned}',
              onTap: _startTyping,
            ),
      child: _isTyping
          ? ArcsField(
              label: _forEveryDay ? _words.usualBurn : _words.burnedToday,
              value: _typed,
              onChanged: (value) => setState(() => _typed = value),
              onSubmitted: _save,
              caption: balance == null
                  ? result
                  : '${_words.pretty(balance.abs())} $result',
            )
          : balance == null
          ? ArcsPrompt(title: _words.addBurned, text: _words.whyBurned)
          : ArcsNumber(value: _words.pretty(balance.abs()), label: result),
    );
  }

  Widget _figures(int? burned, int? goal) {
    final isOver = goal != null && _day.eaten > goal;
    return EnergyFigures([
      EnergyFigure(
        label: _words.eaten,
        value: _words.pretty(_day.eaten),
        mark: .eaten,
      ),
      EnergyFigure(
        label: isOver ? _words.over : _words.left,
        value: goal == null ? '–' : _words.pretty((goal - _day.eaten).abs()),
        mark: isOver ? .overGoal : null,
      ),
      EnergyFigure(
        label: burned == null
            ? _words.burned
            : _burnedToday == null
            ? _words.usualBurn
            : '${_words.burned}, 21:05',
        value: burned == null ? _words.add : _words.pretty(burned),
        mark: _burnedToday == null ? .usualBurn : .burned,
        action: (
          label: burned == null ? _words.addBurned : _words.changeBurned,
          onTap: _startTyping,
        ),
      ),
    ]);
  }

  /// Letters twice as big don't fit into one row
  Widget _typingButtons() => Wrap(
    alignment: .spaceBetween,
    crossAxisAlignment: .center,
    spacing: AppSpacing.sm,
    children: [
      IconButton.filledTonal(
        onPressed: () => setState(() => _isTyping = false),
        tooltip: _words.cancel,
        icon: const AppIcon(AppIcons.close),
      ),
      Segments(
        options: {false: _words.onlyToday, true: _words.everyDay},
        selected: _forEveryDay,
        onChanged: (value) => setState(() => _forEveryDay = value),
        compact: true,
      ),
      FilledButton(
        onPressed: _typed == null ? null : _save,
        child: Text(_words.save),
      ),
    ],
  );
}
