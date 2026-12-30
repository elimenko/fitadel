import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// What people choose for the whole app, with what applies until they do
class const Settings({
  final ThemeMode theme = .system,
  final BackgroundStyle background = .sky,
  final Language language = .system,
});

/// A language of the app
enum Language(
  /// What its speakers call it, so that they find it in any other language
  final String? ownName,
) {
  /// The first language of the phone that the app speaks
  system(null),
  en('English'),
  ru('Русский');

  Locale? get locale => this == system ? null : Locale(name);
}
