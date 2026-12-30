import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// How much a person wants to eat. For now it only says so.
class const GoalsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    header: PageHeader(context.words.goals),
    children: [Text(context.words.goalsComeLater, style: AppTextStyles.body)],
  );
}
