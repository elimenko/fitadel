import 'package:fitadel/l10n/generated/app_localizations.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

class const FitadelApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fitadel',
    theme: buildAppTheme(.light, .sky),
    darkTheme: buildAppTheme(.dark, .sky),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const _Placeholder(),
  );
}

/// Stands in until the first real page exists
class const _Placeholder() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: AppBackground(
      daytime: .midday,
      child: Center(child: Text('Fitadel', style: AppTextStyles.title)),
    ),
  );
}
