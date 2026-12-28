# ADR-0016: Structure the app in layers, with Riverpod for state

- **Status:** Accepted
- **Date:** 2026-12-28

## Context

Most of what the app shows is data from the services: a day's entries and totals, search
results, goals. Each screen has to handle loading, errors and refreshing, and one action
affects several places: logging a food changes the day's totals, the meal's list and the
recent foods.

Flutter provides widgets and basic tools for state, but no app structure. Its architecture
guide recommends two layers: a UI layer with views (widgets) and view models, and a data
layer with repositories and services. It leaves the state management library to each team.
Every screen is built on that choice, so changing it later means rewriting the logic of
all of them.

## Considered options

1. **Riverpod:** state lives in providers, which screens watch.
   - Pros: built for data that has to load: a provider gives its screen loading, data or
     error, keeps the result per key (such as a date) and loads again when it's marked as
     outdated; providers that depend on each other update by themselves; tests can replace
     any provider with a fake.
   - Cons: its rules take time to learn, mainly what rebuilds and when state is discarded;
     major versions change its API (last in 3.0), and it still gets frequent fixes.
2. **Bloc:** screens send events, and a bloc answers with states.
   - Pros: every change is an explicit event and state, easy to follow and test; strict
     conventions that help larger teams; very stable.
   - Cons: more code per screen, because loading, error and refresh states are written by
     hand; keeping loaded data and sharing it between screens is left to us.
3. **`ChangeNotifier` with the `provider` package,** which Flutter's guide uses.
   - Pros: the smallest option, mostly part of the SDK.
   - Cons: loading, errors, caching and refreshing are all written by hand, on state that
     can be changed in place.

## Decision

We will follow the layers of Flutter's guide and use **Riverpod** for state and for wiring
the layers together, because most of our state is server data shared by several screens,
and Riverpod covers that with the least code of our own.

- **Layers.** Widgets show state and pass on what the user does. View models (Riverpod
  notifiers) hold a screen's state and logic. Repositories are the only code that knows
  the API client. Each layer only knows the next one.
- **The design system doesn't know Riverpod.** Its components take plain values and
  callbacks, so they also work in the component catalog and in tests.
- **Providers are written by hand.** Riverpod advises generating them only in projects
  that already generate Dart code. We'll reconsider if the API client needs that tooling.
- **Stable features only.** Riverpod's mutations and offline storage are still marked
  experimental, so we don't use them yet.
- **Navigation with `go_router`,** which Flutter's guide recommends: web addresses, Android
  links and the redirect to sign-in are handled in one place.

## Consequences

**Positive**

- Loading, errors and refreshing work the same way on every screen.
- Screens are tested without a server, by replacing repositories with fakes.
- Offline storage can be added inside the repositories later, without touching screens.

**Negative**

- The logic of every screen depends on Riverpod, which is maintained mainly by one person
  (as is Bloc). Replacing it would mean rewriting the view models, but not the components
  or the repositories' logic.
- Major upgrades of Riverpod will need migration work.
- Layers add files to simple screens.

**Follow-ups**

- Turn on Riverpod's lint rules with the app's skeleton.
- Record the conventions in the app's README with the first real screen.
