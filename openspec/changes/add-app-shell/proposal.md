# Proposal

## Why

The app is one empty page so far. Before the diary, goals and adding food can be built, it
needs what all of them share: a way to move between pages, the look and the language each
person prefers, and an icon to find it by. With that in place first, every later page is
translated, themed and reachable from the day it's written.

Roadmap, Phase 5: all of "Appearance settings" and of "App icon, start screen and browser
tab icon", part of "Flutter app" and of "English and Russian localization". This is the
first of three changes in Step 5; `add-android-sign-in` follows on the same branch.

## What Changes

- **Main pages.** Diary, Goals and Settings, with a bar to switch between them and a button
  that adds food from any of them. Diary, Goals and Add food only say what will be there;
  Steps 6 to 8 fill them.
- **Look.** People choose a dark or a light theme, or the one of their phone, and a sky or a
  plain background. The sky follows the time of day.
- **Language.** English and Russian: the phone's language, or the one people choose.
- **These choices are kept on the device** and apply from the first page of the next start.
- **A readable status bar.** The phone's clock stays readable while a page scrolls below it.
- **One drawing of the logo.** The app's icon, its start screen, the tab icons and the logo
  on the sign-in pages are all generated from one file. They replace Flutter's own icon.
- **The app needs Android 8 or later**, instead of Android 7.
- **The playground shows the app's real pages** with invented data, so pages get approved
  pictures the way components do.

Non-goals:

- Signing in, or any data from the services: `add-android-sign-in` and Steps 6 to 8.
- The sign-in pages and emails in Russian: `translate-sign-in-pages`, the third change of
  this step.
- The web version's page addresses, installing it, and its icon on an iPhone's home screen:
  Step 9, together with signing in there.

## Assumptions

Choices made while writing this change; confirmed in review, which also picked the icon:

- Step 5 is three changes, because one would have more than 30 tasks (scope).
- The app opens with the Diary. Going back leads from Goals and Settings to the Diary, and
  from there out of the app (spec `app/navigation`: Main pages, Going back).
- Until people choose, the theme and the language follow the phone and the background is the
  sky (specs `app/appearance`: Choosing the theme, Choosing the background; `app/language`:
  Choosing the language).
- Morning starts at 5:00, midday at 11:00, evening at 17:00 and night at 22:00, all year
  round (spec `app/appearance`: The sky follows the day).
- A phone in a language the app doesn't speak gets English (spec `app/language`: Choosing
  the language).
- The choices belong to the device, not to the account: a phone and a browser can differ
  (spec `app/appearance`: Choices are kept).
- The start screen follows the phone's theme, even for people who chose another one in the
  app: Android draws it before the app runs (spec `app/appearance`: One logo everywhere).
- Phones with Android 7 are left out: 0.4% of all phones, and the only ones that would need
  the icon as pictures in five sizes (design.md, decision 5).
- The icon is the logo on the evening sky, to be changed easily later (prototype.md; design.md,
  decision 5).
- The words of the pages, in both languages (prototype.md).

## Capabilities

### New Capabilities

- `app/navigation`: moving around the app, between its main pages, to adding food and back.
- `app/appearance`: how Fitadel looks to a person: the theme and background they choose, the
  sky of the day, and the logo they recognise it by.
- `app/language`: the languages the app speaks and how it picks one.

### Modified Capabilities

None.

## Impact

- `apps/clients/app`: pages, navigation, settings, words, Android resources, web icons and
  the README's conventions.
- `apps/clients/widgetbook`: depends on the app and shows its pages.
- `libs/clients/design-system`: `AppPage` keeps the status bar readable.
- `libs/shared/design-tokens`: the drawing of the logo, and more files generated from it.
- `apps/services/identity`: the logo comes from the generated file; its pages get a tab icon
  and a colour for the browser's bar.
- CI: the check for outdated generated files covers the new ones.
- New packages: `go_router` and `shared_preferences` (Flutter team), `clock` (Dart team), and
  Flutter's own `flutter_localizations` with `intl`.
- APIs, databases, Kafka and the gateway: none.
