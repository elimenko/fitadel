import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A button in a [PageHeader]. The label is for screen readers and tooltips.
typedef HeaderAction = ({AppIcons icon, String label, VoidCallback onPressed});

/// The name of an `AppPage`. It scrolls away with the content.
class const PageHeader(
  final String title, {
  final String? subtitle,

  /// Closes the page or goes back. Only for a page on top of another one, whose
  /// title is smaller.
  final HeaderAction? leave,
  final HeaderAction? action,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = leave == null ? AppTextStyles.title : AppTextStyles.heading;
    // What can be seen of the buttons lines up with the content below, so the
    // area around them that reacts to a finger reaches into the margins
    return Padding(
      padding: .only(
        left: leave == null ? AppSpacing.xl : AppSpacing.sm,
        right: action == null ? AppSpacing.xl : 18,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          if (leave case (:final icon, :final label, :final onPressed))
            IconButton(
              onPressed: onPressed,
              tooltip: label,
              icon: AppIcon(icon, size: 24),
            ),
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              spacing: 2,
              children: [
                // Screen readers say it when the page opens
                Semantics(
                  header: true,
                  namesRoute: true,
                  child: Text(title, style: style),
                ),
                if (subtitle case final subtitle?)
                  // Not in the soft colour: the midday sun is behind it
                  Text(subtitle, style: AppTextStyles.body),
              ],
            ),
          ),
          if (action case (:final icon, :final label, :final onPressed))
            IconButton.filledTonal(
              onPressed: onPressed,
              tooltip: label,
              style: IconButton.styleFrom(
                backgroundColor: colors.controlOnBackground,
              ),
              icon: AppIcon(icon),
            ),
        ],
      ),
    );
  }
}

/// The name of a part of a page
class const SectionTitle(final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: AppTextStyles.labelStrong.copyWith(color: context.colors.textSoft),
    ),
  );
}
