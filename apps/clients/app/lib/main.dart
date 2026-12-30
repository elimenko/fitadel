import 'package:fitadel/app.dart';
import 'package:fitadel/server.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:fitadel/sign_in/browser.dart';
import 'package:fitadel/sign_in/identity_client.dart';
import 'package:fitadel/sign_in/sign_in_repository.dart';
import 'package:fitadel/sign_in/sign_in_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsRepository.open();
  final signIn = kIsWeb
      ? null
      : SignInRepository.open(
          IdentityClient(serverUrl, http.Client()),
          const PhoneBrowser(),
          const SignInStorage(),
        );
  runApp(
    ProviderScope(
      overrides: [
        // Before the first page, or it would be the wrong one or have the wrong
        // look for a moment
        settingsRepositoryProvider.overrideWithValue(await settings),
        signInRepositoryProvider.overrideWithValue(await signIn),
      ],
      child: const FitadelApp(),
    ),
  );
}
