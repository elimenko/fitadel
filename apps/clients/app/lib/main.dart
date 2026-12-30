import 'package:fitadel/app.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before the first page, or it would have the wrong look for a moment
  final settings = await SettingsRepository.open();
  runApp(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
      child: const FitadelApp(),
    ),
  );
}
