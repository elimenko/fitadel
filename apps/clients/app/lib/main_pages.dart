import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of the main pages, with the bar that leads from one to another.
/// Going back leads to the Diary first, and from there out of the app.
class const MainPages({
  /// Which one is open: 0 is the Diary, 1 are the Goals, 2 are the Settings
  required final int selected,
  required final ValueChanged<int> onSelected,
  required final VoidCallback onAddFood,

  /// The page that is open
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: selected == 0,
    onPopInvokedWithResult: (hasLeft, _) {
      if (!hasLeft) onSelected(0);
    },
    child: Scaffold(
      body: child,
      bottomNavigationBar: AppNavigationBar(
        destinations: [
          (icon: AppIcons.diary, label: context.words.diary),
          (icon: AppIcons.goals, label: context.words.goals),
          (icon: AppIcons.settings, label: context.words.settings),
        ],
        selected: selected,
        onSelected: onSelected,
        onAdd: onAddFood,
        addLabel: context.words.addFood,
      ),
    ),
  );
}
