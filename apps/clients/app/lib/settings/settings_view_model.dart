import 'dart:async';

import 'package:fitadel/settings/settings.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final NotifierProvider<SettingsViewModel, Settings> settingsProvider =
    NotifierProvider(SettingsViewModel.new);

/// The settings that every page follows
class SettingsViewModel extends Notifier<Settings> {
  @override
  Settings build() => ref.watch(settingsRepositoryProvider).stored;

  /// Changes what is given, at once and for the next start
  void change({
    ThemeMode? theme,
    BackgroundStyle? background,
    Language? language,
  }) {
    state = Settings(
      theme: theme ?? state.theme,
      background: background ?? state.background,
      language: language ?? state.language,
    );
    unawaited(
      ref
          .read(settingsRepositoryProvider)
          .save(theme: theme, background: background, language: language),
    );
  }
}
