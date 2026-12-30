import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

class const SettingsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    header: PageHeader(context.words.settings),
    children: const [],
  );
}
