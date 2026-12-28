# ADR-0015: Use Flutter for the Android and web app

- **Status:** Accepted
- **Date:** 2026-12-28

## Context

Fitadel needs an Android app and a web app with the same features: sign-in, the diary,
adding food and goals. The first plan was two separate frontends, React micro-frontends
on the web and a React Native app, which ADR-0002 to ADR-0004 still mention. None of it
has been built.

What shapes the choice now:

- One developer builds and maintains every screen.
- The design is our own, not a platform's: progress arcs, a sky that follows the time of
  day, coloured nutrients. It should look the same on Android and on the web.
- Android comes first; the web version follows with the same design.
- The app scans barcodes with the camera and signs in through the system browser.
- The services are written in TypeScript and describe their APIs in OpenAPI files.

The design system, the app's skeleton and its CI all depend on this choice, so it has to
be made before them.

## Considered options

1. **Flutter:** one Dart codebase for both platforms.
   - Pros: each screen and component is built once; Flutter draws every pixel itself, so
     a custom design is the normal case and looks the same everywhere; widget tests and
     screenshot comparisons ("golden" tests) are part of the SDK and run without a device.
   - Cons: no types shared with the services; a second toolchain next to Node, whose
     best-known Nx plugin hasn't been updated since March 2025; on the web it draws to a
     canvas, so the first load is several megabytes and support for screen readers has to
     be switched on.
2. **React Native with React Native for Web:** one TypeScript codebase for both platforms.
   - Pros: TypeScript throughout, so types and validation rules can be shared with the
     services; real HTML elements on the web.
   - Cons: custom graphics need an extra drawing library; text, inputs and shadows come
     from each platform, so an identical look takes extra work and testing.
3. **Two apps:** React on the web, React Native on Android (the first plan).
   - Pros: the best fit for each platform; types shared with the services.
   - Cons: every screen is built and tested twice; micro-frontends solve a problem of
     several teams releasing independently, which this project doesn't have.

## Decision

We will use **Flutter** for both platforms, because one developer then builds each screen
once, and because a custom design is what it does best. It is also chosen deliberately to
learn Flutter.

- **Types come from the contract.** The app's API client is generated from the services'
  `openapi.json`, so a breaking API change shows up as a compile error.
- **Nx runs Flutter too.** Flutter projects get our own `lint`, `test` and `build`
  targets, so `nx affected` and CI cover them like any other project. Dart dependencies
  are managed by pub, next to pnpm.
- **Material comes from the `material_ui` package.** The copy inside the Flutter SDK is
  deprecated since Flutter 3.50.
- **Sign-in pages stay HTML and CSS,** served by `identity`: sign-in happens in the
  browser, so every client uses the same pages.
- **ADR-0003 and ADR-0004 now apply to TypeScript only.** Dart code is tested with
  Flutter's own test runner.

## Consequences

**Positive**

- One set of screens, components and tests for both platforms.
- The same code could later become an iOS app, which isn't planned.

**Negative**

- Validation rules exist twice: in TypeScript in the services and in Dart in the forms.
  The services stay the authority.
- Developers and CI need the Flutter and Android SDKs: several gigabytes, and slower
  pipelines.
- The web version loads more slowly than a React app would, and its accessibility has to
  be switched on and tested separately.
- Module Federation is dropped from the project.

**Follow-ups**

- The app's structure and state management (ADR-0016) and its design tokens (ADR-0017).
- Choose the API client generator when the first screen needs it, and test it against our
  OpenAPI 3.1 files.
- Measure the web version's first load and test it with a screen reader before release.
