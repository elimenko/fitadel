import 'package:fitadel/l10n/words.dart';
import 'package:fitadel/router.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class const FitadelApp({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    routerConfig: ref.watch(routerProvider),
    title: 'Fitadel',
    theme: buildAppTheme(.light, .sky),
    darkTheme: buildAppTheme(.dark, .sky),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
  );
}
