# Proposal

## Why

A diary belongs to one person, so the app has to know who is using it before it can load or
save anything. Every page of Steps 6 to 8 starts from here. The accounts, the sign-in pages
and the tokens exist since Phase 2; what's missing is the app's side of them.

Roadmap, Phase 5: the sign-in of "Flutter app, one codebase for Android and web". This is the
second of three changes in Step 5 and builds on `add-app-shell`.

## What Changes

- **A welcome page** for people who aren't signed in, with one button.
- **Signing in happens in the phone's browser**, on the pages Fitadel already has. So a
  password, Google, a new account and a forgotten password all work from the first day, and
  the app never sees a password.
- **People stay signed in**, without a connection too, until they haven't used the app for 90
  days or their sign-in is a year old.
- **Settings show whose account it is and offer to sign out**, which also ends the sign-in on
  the server.
- **Every sign-in from the app asks for it**, even when the browser still knows the person.
  Otherwise another app on the phone that calls itself Fitadel would get in without anyone
  noticing. This was tried with our version of the OpenID Provider.
- **`identity` knows the app** as the client `fitadel-android`, in production too, and lets
  clients end a sign-in (token revocation).

Non-goals:

- Signing in to the web version: Step 9, through a backend-for-frontend. Until then its
  welcome page says so.
- A verified return address (App Link), which the page on authentication planned for this
  client. It needs a domain of our own: the roadmap has the domain in Phase 6 and the link in
  Phase 8.
- The sign-in pages in Russian: the next change. The app already tells them its language.
- Unlocking the app with a fingerprint, signing out on every device, deleting the account.
- Loading data with the access token: Step 6.

## Assumptions

Choices made while writing this change; confirmed in review:

- A sign-in ends after 90 days without use, and after a year in any case (spec: Staying
  signed in).
- Signing out asks first (spec: Signing out).
- Settings show the email address, not the name, because the name is optional (spec: Whose
  account it is).
- The browser itself stays signed in to Fitadel for up to 14 days after someone signs out of
  the app. Nothing uses that while every sign-in asks; Step 9 has to decide it for the web
  version (design.md, Risks).
- When the connection breaks at the very moment the app renews its sign-in, the person has to
  sign in again. We measure how often that happens before softening the rule that causes it
  (design.md, decision 5).
- The sign-in is neither backed up nor copied, so on a new phone people sign in again (spec:
  The sign-in stays on the phone).
- The words, in both languages (prototype.md).

## Capabilities

### New Capabilities

- `app/sign-in`: who may see the app's pages, how a person signs in and out, and how long
  they stay signed in.

### Modified Capabilities

- `app/navigation`: the app opens with the Diary only for a person who is signed in.

## Impact

- `apps/clients/app`: the welcome page, the account in Settings, the code that signs in, and
  the Android manifest (the permission to use the internet, the way back from the browser, no
  backup).
- `libs/clients/design-system`: the logo as a component, and room at the lower end of a page.
- `apps/services/identity`: the new client, its lifetimes, the rule that it always asks,
  revocation, codes left out of its request log, integration tests.
- [ADR-0018](../../../../docs/adr/README.md) on signing in through the browser, and the pages on
  [authentication](../../../../docs/architecture/authentication.md) and the
  [system overview](../../../../docs/architecture/overview.md).
- Gateway and databases: none. `/oidc/` is routed already, and no table changes.
- New packages: `oauth2` and `http` (Dart team), `flutter_web_auth_2` and
  `flutter_secure_storage` (community).
