import 'package:fitadel/settings/settings.dart';
import 'package:fitadel/settings/settings_page.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:fitadel/sign_in/account.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/pages/page_of_app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final settingsUseCases = WidgetbookComponent(
  name: 'Settings',
  useCases: [
    WidgetbookUseCase(
      name: 'Choosing a theme',
      builder: (context) => _settings(
        context,
        theme: Theme.brightnessOf(context) == .dark ? .dark : .light,
      ),
    ),
    WidgetbookUseCase(name: 'Plain background', builder: _settings),
    WidgetbookUseCase(
      name: 'The app in Russian',
      builder: (context) => Localizations.override(
        context: context,
        locale: const Locale('ru'),
        child: _settings(context, language: .ru, daytime: .night),
      ),
    ),
    WidgetbookUseCase(
      name: 'Looking at the account',
      builder: (context) =>
          _settings(context, email: 'aleksandra.konstantinova@example.com'),
    ),
    WidgetbookUseCase(
      name: 'Changing their mind',
      builder: (context) => Navigator(
        onGenerateInitialRoutes: (navigator, _) => [
          MaterialPageRoute<void>(builder: (_) => _settings(context)),
          DialogRoute<bool>(
            context: navigator.context,
            builder: (_) => const SignOutQuestion(),
          ),
        ],
      ),
    ),
  ],
);

/// Settings with these choices. The background is the one that the playground
/// shows, so that the page never contradicts itself.
Widget _settings(
  BuildContext context, {
  ThemeMode theme = .system,
  Language language = .system,
  Daytime daytime = .midday,
  String email = 'anna@example.com',
}) => pageOfApp(
  const SettingsPage(),
  inBar: 2,
  daytime: daytime,
  signIn: SignedIn(email),
  data: [
    settingsRepositoryProvider.overrideWithValue(
      _InventedSettings(
        Settings(
          theme: theme,
          background: context.skies == null ? .plain : .sky,
          language: language,
        ),
      ),
    ),
  ],
);

/// Keeps nothing
class const _InventedSettings(@override final Settings stored)
    implements SettingsRepository {
  @override
  Future<void> save({
    ThemeMode? theme,
    BackgroundStyle? background,
    Language? language,
  }) async {}
}
