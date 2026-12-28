import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final colorUseCases = WidgetbookComponent(
  name: 'Colours',
  useCases: [
    WidgetbookUseCase(name: 'By role', builder: (_) => const _ColorsByRole()),
  ],
);

class const _ColorsByRole() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppBackground(
    daytime: .midday,
    dimmed: true,
    child: GridView.extent(
      maxCrossAxisExtent: 200,
      childAspectRatio: 4.5,
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        for (final MapEntry(key: role, value: color)
            in context.colors.byRole.entries)
          Row(
            spacing: AppSpacing.sm,
            children: [
              Container(
                width: 40,
                height: 28,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(color: context.colors.outline),
                  borderRadius: BorderRadius.circular(AppRadii.small),
                ),
              ),
              Expanded(child: Text(role, style: AppTextStyles.label)),
            ],
          ),
      ],
    ),
  );
}
