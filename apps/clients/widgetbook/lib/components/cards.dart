import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/state_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final cardUseCases = WidgetbookComponent(
  name: 'Cards and rows',
  useCases: [
    WidgetbookUseCase(
      name: 'Card and ListTile',
      builder: (_) => StateSheet({
        'Card': const Card(
          child: SizedBox(height: 80, child: Center(child: Text('Content'))),
        ),
        'A message that something went wrong': Builder(
          builder: (context) => Card(
            child: ListTile(
              leading: const AppIcon(AppIcons.problem),
              iconColor: context.colors.error,
              title: const Text(
                'Can’t reach Fitadel. Try again.',
                style: AppTextStyles.body,
              ),
            ),
          ),
        ),
        'With rows': Card(
          child: Column(
            children: [
              ListTile(title: const Text('Banana'), onTap: () {}),
              const Divider(),
              ListTile(
                title: const Text('Oatmeal'),
                subtitle: const Text('60 g'),
                trailing: const Text('222'),
                onTap: () {},
              ),
              const Divider(),
              ListTile(
                leading: const AppIcon(AppIcons.calendar),
                title: const Text('Starts'),
                subtitle: const Text('Now: 2,100 kcal, since 1 December'),
                trailing: const AppIcon(AppIcons.next, size: 18),
                onTap: () {},
              ),
            ],
          ),
        ),
      }),
    ),
  ],
);
