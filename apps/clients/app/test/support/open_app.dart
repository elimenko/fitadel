import 'package:fitadel/main.dart' as app;
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_browser.dart';
import 'fake_identity.dart';
import 'fake_secure_storage.dart';

/// What the app finds outside of itself, new each time [openApp] is called
late FakeIdentity identity;
late FakeBrowser browser;
late FakeSecureStorage storage;

/// Opens the app on a phone with this screen, theme and [languages], where an
/// earlier start of the app has [stored] something. The person signed in then,
/// or never did.
Future<void> openApp(
  WidgetTester tester, {
  bool signedIn = true,
  Size screen = const Size(390, 844),
  Brightness theme = .light,
  List<Locale> languages = const [Locale('en', 'US')],
  Map<String, Object> stored = const {},
}) async {
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1;
  tester.platformDispatcher
    ..platformBrightnessTestValue = theme
    ..localesTestValue = languages;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(stored);
  identity = FakeIdentity()..refreshToken = signedIn ? 'secret-old' : null;
  browser = FakeBrowser.install(identity.signIn);
  storage = FakeSecureStorage.install(
    stored: signedIn ? FakeSecureStorage.signedIn : null,
  );
  tester.binding.handleAppLifecycleStateChanged(.resumed);
  await _start();
  await tester.pumpAndSettle();
}

Future<void> _start() => http.runWithClient(app.main, () => identity.client);

/// Closes the app and starts it again. Only its first picture is there then.
Future<void> startAgain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await _start();
}

/// Goes from the app to another one, or to the browser
void leaveApp(WidgetTester tester) => tester.binding
  ..handleAppLifecycleStateChanged(.inactive)
  ..handleAppLifecycleStateChanged(.hidden)
  ..handleAppLifecycleStateChanged(.paused);

/// Comes back to the app
Future<void> returnToApp(WidgetTester tester) async {
  tester.binding
    ..handleAppLifecycleStateChanged(.hidden)
    ..handleAppLifecycleStateChanged(.inactive)
    ..handleAppLifecycleStateChanged(.resumed);
  await tester.pumpAndSettle();
}

/// Presses the button to sign in, in any language. What happens in the browser
/// then is up to [browser].
Future<void> signIn(WidgetTester tester) async {
  await tester.tap(find.byType(MainButton));
  await tester.pumpAndSettle();
}

/// Taps the name of a main page in the bar
Future<void> goTo(WidgetTester tester, String page) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(page)),
  );
  await tester.pumpAndSettle();
}

/// Presses the back button of the phone
Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Opens every page for people who are signed in, one after the other and in
/// any language, and lets [look] at each
Future<void> onEveryPage(WidgetTester tester, void Function() look) async {
  Future<void> open(AppIcons icon) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppNavigationBar),
        matching: find.byWidgetPredicate(
          (widget) => widget is AppIcon && widget.icon == icon,
        ),
      ),
    );
    await tester.pumpAndSettle();
    look();
  }

  await open(AppIcons.diary);
  await open(AppIcons.goals);
  await open(AppIcons.settings);
  await open(AppIcons.add);
  await goBack(tester);
}

/// The title of the page that is open
String openPage(WidgetTester tester) =>
    tester.widget<PageHeader>(find.byType(PageHeader)).title;
