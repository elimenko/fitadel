import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Searching a food and adding it to the diary. For now it only says so.
class const AddFoodPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    header: PageHeader(
      context.words.addFood,
      leave: (
        icon: AppIcons.close,
        label: context.words.close,
        onPressed: () => Navigator.maybePop(context),
      ),
    ),
    children: [
      Text(context.words.addFoodComesLater, style: AppTextStyles.body),
    ],
  );
}
