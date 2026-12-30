import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final logoUseCases = WidgetbookComponent(
  name: 'Logo',
  useCases: [
    WidgetbookUseCase(
      name: 'With the name',
      // At the height it's meant for: the contrast test measures it there
      builder: (_) => const AppPage(
        daytime: .midday,
        dimmed: true,
        children: [
          SizedBox(height: 150),
          Column(
            spacing: AppSpacing.xxl,
            children: [
              AppLogo(width: 132),
              Text('Fitadel', style: AppTextStyles.display),
            ],
          ),
        ],
      ),
    ),
  ],
);
