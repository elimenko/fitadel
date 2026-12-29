import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/nutrient_amounts.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A food that one tap logs with its usual amount. After that, the row opens to
/// change the amount.
class const QuickAddTile({
  required final String title,

  /// "150 g, 248 kcal"
  required final String detail,
  required final bool isAdded,

  /// The button at the end: a plus, or a tick after the food was added
  required final VoidCallback onPressed,

  /// What the button does: "Add rice, 200 g"
  required final String actionLabel,

  /// A tap on the food itself
  final VoidCallback? onTap,

  /// What the amount contains. Opens above the [editor]: there no finger covers
  /// the numbers while they change.
  final NutrientAmounts? nutrients,

  /// Opens below the food while its amount can be changed, such as an
  /// `AmountStepper`
  final Widget? editor,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: .topCenter,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          ListTile(
            title: Text(title),
            subtitle: Text(detail),
            onTap: onTap,
            contentPadding: const EdgeInsets.only(
              left: AppSpacing.lg,
              right: AppSpacing.sm,
            ),
            trailing: isAdded
                ? IconButton.filled(
                    onPressed: onPressed,
                    tooltip: actionLabel,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.selected,
                      foregroundColor: colors.onSelected,
                    ),
                    icon: const AppIcon(AppIcons.done, weight: 2.2),
                  )
                : IconButton.outlined(
                    onPressed: onPressed,
                    tooltip: actionLabel,
                    icon: const AppIcon(AppIcons.add),
                  ),
          ),
          if (nutrients case final nutrients?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: nutrients,
            ),
          if (editor case final editor?)
            Padding(
              // A text button at the end lines up with the edge of the row's
              // words: it has 12 of its own
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.xs,
                AppSpacing.md,
              ),
              child: editor,
            ),
        ],
      ),
    );
  }
}
