import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final iconUseCases = WidgetbookComponent(
  name: 'Icons',
  useCases: [
    WidgetbookUseCase(name: 'By name', builder: (_) => const _IconsByName()),
  ],
);

class const _IconsByName() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    dimmed: true,
    children: [
      Wrap(
        spacing: AppSpacing.xxl,
        runSpacing: AppSpacing.xxl,
        children: [
          for (final icon in AppIcons.values)
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(64),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  AppIcon(icon, size: 32),
                  Text(icon.name, style: AppTextStyles.caption),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}
