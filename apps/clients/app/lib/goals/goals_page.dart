import 'package:fitadel/daytime.dart';
import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// How much a person wants to eat. For now it only says so.
class const GoalsPage({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
    daytime: ref.watch(daytimeProvider),
    header: PageHeader(context.words.goals),
    children: [Text(context.words.goalsComeLater, style: AppTextStyles.body)],
  );
}
