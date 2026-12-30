import 'package:fitadel/daytime.dart';
import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What a person ate and burned on a day. For now it only says so.
class const DiaryPage({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
    daytime: ref.watch(daytimeProvider),
    header: PageHeader(context.words.diary),
    children: [Text(context.words.diaryComesLater, style: AppTextStyles.body)],
  );
}
