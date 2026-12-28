import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final buttonUseCases = WidgetbookComponent(
  name: 'Buttons',
  useCases: [
    WidgetbookUseCase(
      name: 'Main action',
      builder: (_) => StateSheet({
        'MainButton, once per screen': MainButton(
          onPressed: () {},
          child: const Text('Save goal'),
        ),
        'Disabled': const MainButton(onPressed: null, child: Text('Save goal')),
        'With an icon': Align(
          alignment: .centerLeft,
          child: MainButton(
            onPressed: () {},
            label: 'Add food',
            child: const AppIcon(AppIcons.add, weight: 2.4),
          ),
        ),
      }),
    ),
    WidgetbookUseCase(
      name: 'Other actions',
      builder: (_) => StateSheet({
        'FilledButton: the main action of a small area': _row([
          FilledButton(onPressed: () {}, child: const Text('Save')),
          const FilledButton(onPressed: null, child: Text('Save')),
        ]),
        'FilledButton.tonal: another action': _row([
          FilledButton.tonal(
            onPressed: () {},
            child: const Text('Copy yesterday’s breakfast'),
          ),
          FilledButton.tonalIcon(
            onPressed: () {},
            icon: const AppIcon(AppIcons.calendar, size: 18),
            label: const Text('Today'),
          ),
        ]),
        'OutlinedButton: one of several suggestions': _row([
          OutlinedButton(onPressed: () {}, child: const Text('Oatmeal')),
          OutlinedButton(onPressed: () {}, child: const Text('Banana')),
        ]),
        'TextButton: an action people rarely need': _row([
          TextButton(onPressed: () {}, child: const Text('Remove')),
        ]),
        'IconButton, always with a tooltip': _row([
          IconButton(
            onPressed: () {},
            tooltip: 'Add to lunch',
            icon: const AppIcon(AppIcons.add),
          ),
          IconButton.filledTonal(
            onPressed: () {},
            tooltip: 'Cancel',
            icon: const AppIcon(AppIcons.close),
          ),
          IconButton.outlined(
            onPressed: () {},
            tooltip: '10 g less',
            icon: const AppIcon(AppIcons.remove),
          ),
        ]),
      }),
    ),
  ],
);

Widget _row(List<Widget> children) =>
    Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: children);
