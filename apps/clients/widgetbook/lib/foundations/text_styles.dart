import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final textStyleUseCases = WidgetbookComponent(
  name: 'Text styles',
  useCases: [
    WidgetbookUseCase(
      name: 'By role',
      builder: (_) => const _TextStylesByRole(),
    ),
  ],
);

class const _TextStylesByRole() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppBackground(
    daytime: .midday,
    dimmed: true,
    child: ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        for (final MapEntry(key: role, value: style)
            in AppTextStyles.byRole.entries) ...[
          Text(
            role,
            style: AppTextStyles.label.copyWith(color: context.colors.textSoft),
          ),
          Text(
            // The biggest styles are for numbers only
            style.fontSize! > 50 ? '1 025' : 'Сегодня 1 025 ккал, Today',
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    ),
  );
}
