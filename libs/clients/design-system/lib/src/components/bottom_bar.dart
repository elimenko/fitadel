import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/main_button.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Stays at the bottom of a page: a short summary and what to do next, or the
/// [AppNavigationBar]
class const BottomBar({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.navigation,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The main pages of the app, and the button that adds food from any of them
class const AppNavigationBar({
  required final List<({AppIcons icon, String label})> destinations,
  required final int selected,
  required final ValueChanged<int> onSelected,
  required final VoidCallback onAdd,

  /// For screen readers: "Add food"
  required final String addLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BottomBar(
    child: Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: NavigationBar(
            selectedIndex: selected,
            onDestinationSelected: onSelected,
            destinations: [
              for (final (:icon, :label) in destinations)
                NavigationDestination(
                  icon: AppIcon(icon),
                  selectedIcon: AppIcon(icon, weight: 2),
                  label: label,
                ),
            ],
          ),
        ),
        MainButton(
          onPressed: onAdd,
          label: addLabel,
          child: const AppIcon(AppIcons.add, weight: 2.4),
        ),
      ],
    ),
  );
}
