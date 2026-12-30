import 'package:fitadel/settings/settings.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final Provider<SettingsRepository> settingsRepositoryProvider = Provider(
  (_) => throw UnimplementedError('main() opens it before the first page'),
);

/// Keeps the settings on the device, each choice under its name
class SettingsRepository(
  final SharedPreferencesAsync _storage,

  /// The settings when the app started
  final Settings stored,
) {
  static Future<SettingsRepository> open() async {
    final storage = SharedPreferencesAsync();
    var stored = const <String, Object?>{};
    try {
      stored = await storage.getAll(
        allowList: const {'theme', 'background', 'language'},
      );
    } on Object catch (error, stack) {
      // Choices that can't be read count as not chosen
      _report('reading', error, stack);
    }
    // Null for a choice that this version of the app doesn't have
    T? read<T extends Enum>(String key, List<T> choices) =>
        choices.asNameMap()[stored[key]];

    const defaults = Settings();
    return SettingsRepository(
      storage,
      Settings(
        theme: read('theme', ThemeMode.values) ?? defaults.theme,
        background:
            read('background', BackgroundStyle.values) ?? defaults.background,
        language: read('language', Language.values) ?? defaults.language,
      ),
    );
  }

  /// Keeps these choices for the next start, and the others as they are. If the
  /// device can't, they last until the app is closed.
  Future<void> save({
    ThemeMode? theme,
    BackgroundStyle? background,
    Language? language,
  }) async {
    try {
      for (final (key, choice) in [
        ('theme', theme),
        ('background', background),
        ('language', language),
      ]) {
        if (choice != null) await _storage.setString(key, choice.name);
      }
    } on Object catch (error, stack) {
      _report('keeping', error, stack);
    }
  }

  /// Writes to the device's log what the app goes on without
  static void _report(String what, Object error, StackTrace stack) =>
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'fitadel',
          context: ErrorDescription('while $what the settings'),
        ),
      );
}
