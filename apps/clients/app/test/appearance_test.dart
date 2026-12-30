/// The scenarios of openspec/specs/app/appearance about what people choose
library;

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'support/open_app.dart';

void main() {
  /// How the page that is open looks
  (Brightness, BackgroundStyle) look(WidgetTester tester) {
    final page = tester.element(find.byType(PageHeader));
    return (Theme.brightnessOf(page), page.skies == null ? .plain : .sky);
  }

  Future<void> choose(WidgetTester tester, String option) async {
    await goTo(tester, 'Settings');
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  Future<void> changePhone(WidgetTester tester, Brightness theme) async {
    tester.platformDispatcher.platformBrightnessTestValue = theme;
    await tester.pumpAndSettle();
  }

  testWidgets('Following the phone', (tester) async {
    await openApp(tester);
    expect(look(tester), (Brightness.light, BackgroundStyle.sky));

    await changePhone(tester, .dark);

    expect(look(tester), (Brightness.dark, BackgroundStyle.sky));
  });

  testWidgets('Choosing a theme', (tester) async {
    await openApp(tester);

    await choose(tester, 'Dark');

    const dark = (Brightness.dark, BackgroundStyle.sky);
    await onEveryPage(tester, () => expect(look(tester), dark));
    for (final theme in [Brightness.dark, Brightness.light]) {
      await changePhone(tester, theme);
      expect(look(tester), dark);
    }
  });

  testWidgets('Plain background', (tester) async {
    await openApp(tester);

    await choose(tester, 'Plain');

    for (final theme in Brightness.values) {
      await changePhone(tester, theme);
      await onEveryPage(
        tester,
        () => expect(look(tester), (theme, BackgroundStyle.plain)),
      );
    }
  });

  testWidgets('The next start', (tester) async {
    await openApp(tester, theme: .dark);
    await choose(tester, 'Light');
    await choose(tester, 'Plain');

    await startAgain(tester);

    expect(look(tester), (Brightness.light, BackgroundStyle.plain));
  });

  testWidgets("A choice the app doesn't know", (tester) async {
    await openApp(
      tester,
      stored: {'theme': 'sepia', 'background': 'plain', 'language': 'ru'},
    );

    for (final theme in Brightness.values) {
      await changePhone(tester, theme);
      expect(look(tester), (theme, BackgroundStyle.plain));
    }
    expect(openPage(tester), 'Дневник');
  });

  testWidgets("goes on with a storage that doesn't work", (tester) async {
    await openApp(tester);
    SharedPreferencesAsyncPlatform.instance = _BrokenStorage();

    await startAgain(tester);
    await tester.pump();

    expect(look(tester), (Brightness.light, BackgroundStyle.sky));
    expect(tester.takeException(), isA<PlatformException>());

    await choose(tester, 'Dark');

    expect(look(tester), (Brightness.dark, BackgroundStyle.sky));
    expect(tester.takeException(), isA<PlatformException>());
  });
}

final class _BrokenStorage extends InMemorySharedPreferencesAsync {
  new() : super.empty();

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'broken');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'broken');
}
