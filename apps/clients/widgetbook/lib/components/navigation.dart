import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/interactive.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final headerUseCases = WidgetbookComponent(
  name: 'Page header',
  useCases: [
    WidgetbookUseCase(
      name: 'All kinds',
      builder: (_) => StateSheet({
        'A main page': PageHeader(
          'Today',
          subtitle: 'Sunday, 27 December',
          action: (
            icon: AppIcons.calendar,
            label: 'Open calendar',
            onPressed: () {},
          ),
        ),
        'A page on top of another one': PageHeader(
          'Add food',
          leave: (icon: AppIcons.close, label: 'Close', onPressed: () {}),
        ),
        'SectionTitle': const SectionTitle('Often at lunch'),
      }),
    ),
  ],
);

final barUseCases = WidgetbookComponent(
  name: 'Bottom bars',
  useCases: [
    WidgetbookUseCase(
      name: 'All kinds',
      builder: (_) => StateSheet({
        'AppNavigationBar': Interactive(
          initial: 0,
          builder: (selected, onSelected) => AppNavigationBar(
            destinations: const [
              (icon: AppIcons.diary, label: 'Дневник'),
              (icon: AppIcons.goals, label: 'Цели'),
              (icon: AppIcons.settings, label: 'Настройки'),
            ],
            selected: selected,
            onSelected: onSelected,
            onAdd: () {},
            addLabel: 'Добавить еду',
          ),
        ),
        'BottomBar': BottomBar(
          child: Row(
            spacing: AppSpacing.md,
            children: [
              const Expanded(child: Text('2 foods added, 508 kcal')),
              MainButton(onPressed: () {}, child: const Text('Done')),
            ],
          ),
        ),
      }),
    ),
  ],
);
