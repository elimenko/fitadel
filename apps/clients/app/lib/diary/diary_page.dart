import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// What a person ate and burned on a day. For now it only says so.
class const DiaryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    header: PageHeader(context.words.diary),
    children: [Text(context.words.diaryComesLater, style: AppTextStyles.body)],
  );
}
