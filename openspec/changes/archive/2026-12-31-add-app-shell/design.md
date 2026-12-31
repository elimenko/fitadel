# Design

## Context

The app has an empty page, a theme for every combination of dark, light, sky and plain, and
the components for pages and bars ([design system](../../../../libs/clients/design-system/README.md)).
[ADR-0016](../../../../docs/adr/0016-app-layers-with-riverpod.md) sets its layers and `go_router`;
[ADR-0017](../../../../docs/adr/0017-design-tokens-from-one-source.md) the way files are generated
from one source, committed, and checked by CI.

The logo exists once, as hand-written markup in identity's `logo.tsx`. Android and the web
version still have Flutter's icon, as ten pictures.

What this design relies on was tried in the prototype: going back and keeping a page's place
with `go_router` 18.2.1, the app's pages in the playground with invented data, an Android
build with icons made only of vectors, and the Russian plural forms.

## Diagrams

Components of the system: none is added or changed, and the app isn't in the
[overview](../../../../docs/architecture/overview.md) yet because it calls no service. The next
change adds it. Entity-relationship and state: no tables, no lifecycle.

From one drawing to every place that shows the logo:

```mermaid
flowchart LR
  subgraph tokens [libs/shared/design-tokens]
    logo["logo.svg<br/>(new)"]
    json[tokens/*.json]
    generate["tokens-generate<br/>(changed)"]
  end

  subgraph app [apps/clients/app]
    icon["Android: icon<br/>and start screen (new)"]
    webIcon["Web: tab icon<br/>(new)"]
  end

  subgraph identity [apps/services/identity]
    pageLogo["Logo on the pages<br/>(changed)"]
    pageIcon["Tab icon, colour of<br/>the browser's bar (new)"]
  end

  logo -->|shapes| generate
  json -->|colours by role| generate
  generate -->|vector drawables, XML| icon
  generate -->|SVG| webIcon
  generate -->|TypeScript| pageLogo
  generate -->|SVG, TypeScript| pageIcon

  classDef new fill:#d9f2d9,stroke:#2e7d32,color:#000
  classDef changed fill:#fff3c4,stroke:#b7791f,color:#000
  class logo,icon,webIcon,pageIcon new
  class generate,pageLogo changed
```

Starting the app, and changing a setting:

```mermaid
sequenceDiagram
    autonumber
    actor P as Person
    participant M as main()
    participant R as SettingsRepository
    participant S as Storage on the device
    participant V as Settings view model
    participant A as App and its pages

    M->>R: read the settings
    R->>S: theme, background, language
    alt stored, and the app knows the value
        S-->>R: light, plain, ru
    else nothing stored, or a value the app doesn't know
        S-->>R: nothing usable
        R->>R: take the default for this setting only
    end
    R-->>M: settings
    M->>A: first page, already with the right look and language
    P->>A: choose "Dark" in Settings
    A->>V: theme = dark
    V->>A: every page with the new theme
    V-)R: keep it
    R-)S: theme = dark
```

## Goals / Non-Goals

**Goals:**

- The later pages only add a folder, their words and a route.
- A new logo changes one file, and a forgotten place fails in CI.

**Non-Goals:**

- Settings that follow a person from device to device.
- An abstraction over storage or navigation: each has one implementation.

## Decisions

### 1. The bar belongs to the shell, not to the pages

`go_router`'s `StatefulShellRoute.indexedStack` holds the three main pages. They all stay
alive, so each keeps its scroll position and what was typed, and the bar doesn't move when
people switch. Add food is a route above the shell. One `PopScope` around the shell leads
back to the Diary first.

- _A bar in every page_ is simpler, but it slides along with each page change, and pages
  lose their place.
- _Our own stack of pages_ without routes leaves nothing for the web addresses of Step 9 and
  for links that open a page.

### 2. Settings are read before the first page is drawn

`main()` waits for `shared_preferences`, which takes milliseconds, and hands the settings to
the first page. A Riverpod notifier holds them afterwards; the repository is the only code
that knows the storage. Each value is stored under its name (`dark`, `plain`, `ru`), and one
the app doesn't know becomes the default without touching the others.

- _Reading them while the first page is already visible_ shows people the wrong theme or
  language for a moment, at every start.

### 3. The sky follows the clock, not the sun

One provider works out the part of the day, waits until the next one begins, and looks again
when the app comes back to the front, because a phone may have slept or changed its time
zone in between. It takes the time from the Dart team's `clock` package, so that tests can
set it.

- _Real sunrise and sunset_ would need the person's location, which is too much to ask for a
  background.

### 4. Translations with Flutter's own tool, gen-l10n

The words live in `app_en.arb` and `app_ru.arb`. Flutter generates a class from them, so a
word that doesn't exist is a compile error, and plural forms follow the rules of each
language. Material's own words, such as "Back" for screen readers, come with it.

- The generator is silent when a language lacks a word, and people would see English. It
  lists these words in a file, and a test fails unless that list is empty.
- The generated files are committed (ADR-0017). `flutter pub get` writes them again, so CI's
  Flutter job only checks that nothing changed after it.
- Which language it is follows a rule of our own, the first one of the phone that the app
  speaks. Flutter's own rule prefers a later one that matches to the letter: "en" without a
  country before "ru-RU".
- _`slang`_ has shorter calls and groups of words, but it's one more tool and package for
  something the SDK does.
- _`easy_localization`_ looks words up by text while the app runs, so a typing mistake shows
  up on the screen instead of in the build.

This isn't an ADR: both files are in ARB, a format `slang` reads too, so a change of mind
means converting files and renaming calls.

### 5. The logo is an SVG file, and only text files are made from it

`logo.svg` may contain nothing but lines, each with a colour by role
(`var(--color-burned)`). The generator stops with a message for anything else, so a future
logo with filled shapes extends the generator instead of losing a part of itself somewhere.

| Place                  | File                                                                          | Colours                        |
| ---------------------- | ----------------------------------------------------------------------------- | ------------------------------ |
| Android's icon         | vectors for the background and the logo; its shape alone for one-colour icons | dark theme, on the evening sky |
| Android's start screen | a vector, and the colours of both themes                                      | the phone's theme              |
| Tab icons              | one SVG for the web version, one next to the fonts of the sign-in pages       | the browser's theme            |
| Sign-in pages          | the lines of the logo as data in `src/generated`, drawn by `logo.tsx`         | CSS variables, as before       |
| The browser's bar      | the top colour of the midday sky, for the `theme-color` of the sign-in pages  | the browser's theme            |

- **The icon's background is one line in the generator:** the evening sky of the dark theme,
  with its middle colour halfway down. Another sky is another name there. A test keeps the
  outer arc at 3:1 or more along its whole length (ADR-0017): the evening sky has 3.3:1, and
  midday would need its middle colour higher up, at 28% instead of 50%.
- **Android 8 becomes the minimum.** From this version on, an icon can be made of vectors.
  Android 7 needs pictures in five sizes, and with them an image library in the generator or
  pictures exported by hand. [Google's figures](https://dl.google.com/android/studio/metadata/distributions.json)
  of October 2026 have Android 7 on 0.4% of phones.
- _`flutter_launcher_icons` and `flutter_native_splash`_ start from pictures and write about
  twenty more, so a new logo would mean exporting it by hand first.
- Safari shows SVG tab icons
  [since version 26](https://webkit.org/blog/17333/webkit-features-in-safari-26-0/); older
  ones show their own symbol. The icon for an iPhone's home screen may need a picture, which
  Step 9 decides.
- The Content Security Policy of the sign-in pages stays as it is: the tab icon is a file of
  the same service.

### 6. A colour behind the clock, only while a page is scrolled

`AppPage` lays the background colour of the theme behind the status bar, fading out below
it, and brings it in over the first 24 px of scrolling. This is what
[Android's guide](https://developer.android.com/develop/ui/compose/system/system-bars)
recommends for apps that draw up to the edge.

At the bottom, the page continues below the phone's buttons only from Android 15 on. On older
versions these buttons lie on a bar of their own, in the background colour of the app's theme.

- _An opaque bar_ would cut off the sky on every page.
- _Hiding the clock while scrolling_ takes something away that people look for.

### 7. The playground shows the app's real pages

The playground gets the app as a dependency and a folder "Pages", where each use case shows
a page of the app with invented data in place of its repositories. Pages then get the same
approved pictures and checks as components: four themes, narrow phones, letters twice as
large, touch targets and labels. An example page leaves when the app has the real one.

- _Pictures in the app's own tests_ would need all of that a second time.
- _A library for each page_ adds packages with a single user.

The components stay free of Riverpod (ADR-0016): only this folder of the playground uses it.

## Security

- **Access control:** not applicable: no data of a user, and no requests.
- **Authentication and tokens:** not applicable: signing in is the next change.
- **Input validation:** what the device has stored counts as input: a value the app doesn't
  know becomes the default. The generator refuses an SVG with anything but lines.
- **Injection:** the sign-in pages get the logo as data and draw it with React, not as HTML of
  its own. Pages still allow no scripts.
- **API behavior:** not applicable: no endpoint changes. The new tab icon is a static file.
- **Errors and logging:** if the device can't read or keep the settings, the app goes on without
  them and the device's log says why. Nothing else is logged.
- **Data protection:** the device keeps three choices, which say nothing about health. They
  leave it with nobody but the phone's own backup, which the next change switches off.
- **Configuration and secrets:** none. The new packages come from the Flutter and Dart teams;
  the app asks for no new permission.
- **Communication between services:** not applicable.
- **Cryptography:** not applicable.

## Risks / Trade-offs

- [People with a dark app on a light phone see a light start screen for a moment] → Android
  draws it before the app runs. Since Android 12 an app can tell the phone its theme; worth
  adding if it bothers anyone.
- [`shared_preferences` needs two more parts of the Android SDK: platform 35 and CMake, 224 MB
  together. Gradle installs them by itself] → Written down in `platforms.md`. The Flutter job
  in CI gets slower: its time before is in the commit message, its time after in the pull
  request.
- [Every new page needs its words twice from now on] → Wanted: a missing one fails a test.
- [The sky changes from one moment to the next at 17:00] → Rare to be looking at just then; a
  slow change can come later.
- [Whether the icon looks right can only be seen on a phone] → A task checks it there, round
  and in the colours of the wallpaper.
- Cost and scaling: nothing runs on a server.

## Migration Plan

Nothing is released, so there is nothing to migrate. Going back means reverting the commits.
