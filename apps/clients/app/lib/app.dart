import 'package:fitadel/l10n/words.dart';
import 'package:fitadel/router.dart';
import 'package:fitadel/settings/settings_view_model.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class const FitadelApp({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      title: 'Fitadel',
      theme: buildAppTheme(.light, settings.background),
      darkTheme: buildAppTheme(.dark, settings.background),
      themeMode: settings.theme,
      locale: settings.language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
