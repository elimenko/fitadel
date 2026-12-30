import 'package:fitadel/settings/settings.dart';
import 'package:fitadel/settings/settings_page.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/pages/main_pages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        child: _settings(context, language: .ru),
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
}) => ProviderScope(
  overrides: [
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
  child: mainPage(2, const SettingsPage()),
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
