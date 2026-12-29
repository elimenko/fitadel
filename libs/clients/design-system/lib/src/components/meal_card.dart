import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/energy_split.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A meal of a day with what was eaten
class const MealCard({
  required final AppIcons icon,
  required final String title,
  required final VoidCallback onAdd,

  /// For screen readers: "Add to breakfast"
  required final String addLabel,

  /// "429 kcal", or null while the meal is empty
  final String? energy,
  final EnergySplit? split,

  /// A `ListTile` for each food: its name, the amount below, the calories at
  /// the end
  final List<Widget> foods = const [],

  /// Below the foods, such as suggestions
  final Widget? footer,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 6, 6, 6),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                IconTheme.merge(
                  data: IconThemeData(color: colors.textSoft),
                  child: AppIcon(icon),
                ),
                Expanded(
                  // The calories go below the title when both are too wide
                  child: Wrap(
                    alignment: .spaceBetween,
                    crossAxisAlignment: .center,
                    spacing: AppSpacing.sm,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: AppTextStyles.heading),
                      ),
                      if (energy case final energy?)
                        Text(
                          energy,
                          style: AppTextStyles.body.copyWith(
                            color: colors.textSoft,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onAdd,
                  tooltip: addLabel,
                  icon: const AppIcon(AppIcons.add),
                ),
              ],
            ),
          ),
          if (split case final split?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: EnergySplitBar(split),
            ),
          for (final (index, food) in foods.indexed) ...[
            if (index > 0) const Divider(),
            food,
          ],
          ?footer,
        ],
      ),
    );
  }
}
