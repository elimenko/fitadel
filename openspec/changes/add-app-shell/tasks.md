# Tasks

## 1. One drawing of the logo

- [x] 1.1 Add `libs/shared/design-tokens/logo/logo.svg` with the two lines of identity's
      `logo.tsx`, and a module that reads it: size, line width, and each line's shape and
      colour role. It stops with a message for anything else. Verify:
      `pnpm nx test design-tokens` passes, with tests for the real logo, a filled shape, a
      colour that isn't a role, and an unknown role.
- [x] 1.2 Let `tokens-generate` write the logo's lines to
      `apps/services/identity/src/generated/logo.ts`, and use it in `logo.tsx`. Verify:
      `pnpm nx test identity` passes, and the HTML of the sign-in page is the same as before.
- [x] 1.3 Let CI's check for outdated generated files look at the whole checkout instead of two
      patterns, and describe "Changing the logo" in the README of design-tokens. Verify: with
      a changed line in `logo.svg`, `tokens-generate` changes every generated file with a
      logo, and the check fails; put back afterwards.

## 2. Icon, start screen and tab icons

- [x] 2.1 Generate Android's vectors and colours (design.md, decision 5) into
      `apps/clients/app/android/app/src/generated/res`, use them in the manifest, the styles
      and Gradle, set `minSdk` to 26, and delete Flutter's pictures. Verify:
      `pnpm nx build-android app` passes, and `aapt2 dump badging` on the APK shows our icon
      and `minSdkVersion:'26'`.
- [x] 2.2 Generate the tab icon of the web version and of the sign-in pages, and the
      `theme-color` of the sign-in pages, and delete Flutter's web pictures. Verify:
      identity's page test finds the file behind the link; in Chrome and Safari both tabs show
      the logo, in the light and in the dark theme.
- [x] 2.3 Test the contrast of the logo on the icon's background: at least 3:1 along the whole
      outer arc. Verify: `pnpm nx test design-tokens` passes, and the test fails for the midday
      sky with its middle colour halfway down (2.85:1).
- [x] 2.4 Look at the icon on a phone: among other apps, in the colours of the wallpaper, and
      the start screen in both themes. Verify: they look like prototype.md.

## 3. Readable status bar

- [x] 3.1 Add the colour behind the status bar to `AppPage` (design.md, decision 6). Verify:
      `pnpm nx test design-system` passes, with tests that it is absent before scrolling,
      covers the clock afterwards, and never takes a tap. Mutation: the colour stays at
      opacity 0; the test for "Scrolling a long page" fails.
- [x] 3.2 Add the use case "Page / Scrolling a long page" to the playground with approved
      pictures. Verify: they look like prototype.md, and no other picture changes.

## 4. English and Russian

- [x] 4.1 Set up gen-l10n in the app: `l10n.yaml`, `app_en.arb` and `app_ru.arb` with the
      words of prototype.md, and the generated files. Verify: `pnpm nx run-many -t lint test -p app`
      passes.
- [x] 4.2 Test that no language lacks a word, and let CI's Flutter job fail when the generated
      files are outdated. Verify: without one Russian word the test fails; with a changed word
      and the old generated files, the CI step fails; both put back.

## 5. Main pages

- [x] 5.1 Add the routes: the shell with Diary, Goals and Settings, Add food above it, and
      going back (design.md, decision 1). The pages have their title and sentence. Verify:
      `pnpm nx test app` passes with one test for each scenario of `app/navigation`, on a
      screen low enough to scroll. Mutations: going back always leaves the app; the shell
      builds its pages anew each time.
- [x] 5.2 Make the playground depend on the app, and add the folder "Pages" with the use cases
      "Opening the app", "Going to another main page" and "Opening and closing Add food".
      Verify: `pnpm nx test widgetbook` passes, and the approved pictures look like
      prototype.md.
- [x] 5.3 Record the conventions in the app's README (ADR-0016): a folder per feature, which
      file holds what, words, routes, and pages in the playground. Update the playground's
      README. Verify: the new files follow what it says.

## 6. Theme, background and language

- [x] 6.1 Add the settings: values, repository on `shared_preferences`, view model, and reading
      them in `main()` before the first page (design.md, decision 2). Verify: unit tests for
      "The next start", "The next start in the chosen language" and "A choice the app doesn't
      know". Mutation: an unknown value resets every setting.
- [x] 6.2 Build the Settings page and connect theme, background and language to the app.
      Verify: `pnpm nx test app` passes with one test for each remaining scenario of
      "Choosing the theme", "Choosing the background" and of `app/language`. Mutations: "Auto"
      passes English instead of no language; the plain background only reaches the dark theme.
- [x] 6.3 Add the use cases of Settings to the playground: "Choosing a theme", "Plain
      background" and "The app in Russian". Verify: the approved pictures look like
      prototype.md, on a phone 320 wide and with large letters too.
- [x] 6.4 Describe in `docs/development/platforms.md` the two parts of the Android SDK that
      `shared_preferences` needs. Verify: a build with an SDK folder without them installs
      them, as the page says; the time of CI's Flutter job before is in the commit message, the
      time after in the pull request.

## 7. The sky of the day

- [x] 7.1 Add the part of the day (design.md, decision 3) and use it on every page. Verify:
      `pnpm nx test app` passes with tests one minute before and at each of the four hours, for
      "A new part of the day begins" and for "Coming back later". Mutations: `>=` becomes `>`
      at the hour; nothing happens when the app comes back.

## 8. Checks and review

- [x] 8.1 Run `pnpm nx affected -t lint test build`,
      `pnpm exec openspec validate add-app-shell --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all pass.
- [x] 8.2 Go through every scenario on a phone, in a release build. Verify: each does what the
      spec says; differences are fixed or recorded. The round with TalkBack, Android's screen
      reader, is postponed to Phase 8 (in the roadmap).
- [x] 8.3 Run `openspec-verify-change add-app-shell` and ask the change-reviewer subagent to
      review `add-app-shell`; fix or record every finding. Verify: no unresolved blocker or
      critical finding.
