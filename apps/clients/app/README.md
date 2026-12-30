# app

The Fitadel app for Android (8 and later) and the web, built with Flutter
([ADR-0015](../../../docs/adr/0015-flutter-for-android-and-web.md)). Its look comes from
[design-system](../../../libs/clients/design-system/README.md), and its icon from
[design-tokens](../../../libs/shared/design-tokens/README.md#changing-the-logo).

```bash
cd apps/clients/app
flutter run -d chrome   # in the browser
flutter run             # on the phone connected over USB
```

Press `r` in the terminal to reload after a change. For a phone, see
[platforms.md](../../../docs/development/platforms.md).

In the browser there is only the welcome page for now, because nobody can sign in there yet. To
look at the other pages without a phone and a server, open them in the
[playground](../widgetbook/README.md).

| Target                      | What it does                                    |
| --------------------------- | ----------------------------------------------- |
| `pnpm nx test app`          | the tests                                       |
| `pnpm nx build-web app`     | the web version, in `build/web`                 |
| `pnpm nx build-android app` | a debug APK, in `build/app/outputs/flutter-apk` |

### On a phone, with the local stack

The app expects Fitadel at `http://localhost:8080`, which is the gateway of the local stack. On a
phone that address means the phone itself, so `adb` has to lead it to the computer:

```bash
docker compose up -d             # in the repository root
pnpm nx serve identity           # keeps running; its README has the first start
adb reverse tcp:8080 tcp:8080    # the phone's port 8080 leads to the computer's
cd apps/clients/app && flutter run
```

- `adb` is in the folder `platform-tools` of the Android SDK
  ([platforms.md](../../../docs/development/platforms.md)).
- If the app stops reaching Fitadel, run `adb reverse` again: the phone forgets it when it's
  unplugged, and sometimes when it's unlocked.
- For Fitadel somewhere else, add `--dart-define=FITADEL_URL=https://…` to `flutter run` or
  `flutter build`. The app refuses to start with an `http` address other than `localhost`.

## Where things go

The app has the layers of
[ADR-0016](../../../docs/adr/0016-app-layers-with-riverpod.md), sorted by feature:

| What                                                                                        | Where                                                                     |
| ------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| the frame: the start, the look, the sky, the pages' addresses and who may see them, the bar | `main.dart`, `app.dart`, `daytime.dart`, `router.dart`, `main_pages.dart` |
| the server's address, and what goes into the phone's log                                    | `server.dart`, `report.dart`                                              |
| everything that belongs to one feature                                                      | its folder, such as `settings/`                                           |
| a page: shows the state and passes on what people do                                        | `settings_page.dart`                                                      |
| a view model: the state and the logic behind it                                             | `settings_view_model.dart`, a Riverpod notifier                           |
| a repository: the only code that knows a storage or API                                     | `settings_repository.dart`                                                |
| the values they hand to each other                                                          | `settings.dart`                                                           |
| everything the app says                                                                     | `l10n/app_en.arb` and `l10n/app_ru.arb`                                   |

A simple page may have only its own file. Pages that need nothing from outside, such as the bar
of the main pages, take plain values and callbacks like the components of the design system.

## Adding a page

1. Write what it says into both files in `lib/l10n`. The running app and `flutter gen-l10n` turn
   them into Dart, and a page reads them as `context.words.diary`.
2. Add the page to its feature's folder and its address to `router.dart`. Only people who are
   signed in can see it then; everyone else gets to the welcome page.
3. Show it in the playground, under _Pages_, in every state a spec describes
   ([widgetbook](../widgetbook/README.md#adding-a-page-of-the-app)).
4. Write a test for each scenario of the spec and give it the scenario's name.
