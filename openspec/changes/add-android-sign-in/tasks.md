# Tasks

## 1. The decision, tried on a phone

- [x] 1.1 Sign in on a real phone with a throwaway build: the local stack through
      `adb reverse`, the client added by hand, and `flutter_web_auth_2` with an Auth Tab and
      with an ordinary Custom Tab. Verify: with both, signing in, "Cancel" on the page and
      closing the tab each come back to the app as what they are; phone, Android and browser
      versions are in the commit message. If neither works, stop and report.
- [x] 1.2 Add ADR-0018 with the text the user approved, and its row in the index. Verify:
      `pnpm exec prettier --check docs/adr` passes and the link in the index works.

## 2. `identity` knows the app

- [x] 2.1 Add the client `fitadel-android` for every environment, its lifetimes (design.md,
      decision 4), and revocation for a client's own tokens. Verify: integration tests for the
      lifetimes of both clients, "ends the sign-in when a client revokes its token", "doesn't
      revoke another client's token", another return address, and production, where the app's
      client exists and `fitadel-dev` doesn't. Mutation: the 90 days for every client.
- [x] 2.2 Ask for every sign-in of this client (design.md, decision 2). Verify: integration
      tests for "Signing in again" and "Another app in Fitadel's name" with every value of
      `prompt`, and one that `fitadel-dev` still isn't asked twice. Mutation: the rule without
      its condition on the client.
- [x] 2.3 Keep the code out of the request log, and log a sign-out as information (design.md,
      Security). Verify: a test that signs in with the app's client and finds neither the code
      nor a token in the log, and one each for a sign-out and a token used twice. Mutation: the
      header `Location` is logged.
- [x] 2.4 Update `docs/architecture/authentication.md` (status, clients, lifetimes, the app's
      sign-in and signing out) and identity's README (status, clients, revocation). Verify:
      `node tools/docs/check-mermaid.mjs` passes, and no page says that Phase 2 is in progress.

## 3. The app can sign in, without a page yet

- [x] 3.1 Add the address given at build time (design.md, decision 9) and Android's manifest:
      permission for the internet, the way back from the browser, no backup and no copy to
      another phone. Describe running the app on a phone against the local stack in the app's
      README. Verify: unit tests for `https`, `localhost` and any other `http` address; the
      merged manifest of a release build has all four.
- [x] 3.2 Add the client of `identity` on `oauth2`: whether it answers, the request, the answer,
      the claims of the ID token, renewing, revoking, and errors of our own. Verify: unit tests
      with a fake server for each step, "An answer to a sign-in nobody started", a wrong `iss`,
      `aud`, `nonce` and an expired ID token, and that no message holds a token. Mutations: each
      of the five checks left out, one at a time.
- [x] 3.3 Add the encrypted storage. Verify: unit tests that data it can't read counts as signed
      out and is deleted.
- [x] 3.4 Add the repository with the rules of design.md, decisions 1, 5, 6 and 8. Verify: unit
      tests that the try after a closed tab uses an ordinary one, that two requests for a token
      renew once, that the new refresh token is stored before the access token is handed out,
      that only `invalid_grant` ends a sign-in, and that a renewal which finishes after signing
      out stores nothing. Mutations: every error ends the sign-in; storing happens after
      handing out.

## 4. Welcome page

- [x] 4.1 Add `AppLogo`, drawn from the generated logo, the icon of a message and the lower part
      of `AppPage` to the design system, with use cases in the playground. Verify:
      `pnpm nx test design-system` passes, with the logo in the contrast test for a dimmed
      page; the approved pictures look like prototype.md.
- [x] 4.2 Add the welcome page with its view model, and lead everyone who isn't signed in there.
      Verify: `pnpm nx test app` passes with one test for each scenario of "Only for people who
      are signed in", "Signing in" (with a fake browser), "Leaving the sign-in", "A sign-in
      that doesn't work", "Staying signed in", "A sign-in that ended elsewhere" and "The
      sign-in stays on the phone", and a message is announced to screen readers. Mutation: a
      cancelled sign-in counts as failed.
- [x] 4.3 Add the welcome page to the playground: "The first start", "While they sign in", "After
      a long break", "No connection", "An answer to a sign-in nobody started" and "The web
      version". Verify: the approved pictures look like prototype.md.

## 5. The account in Settings

- [ ] 5.1 Show the account in Settings and let people sign out, after a question. Verify:
      `pnpm nx test app` passes with one test for each scenario of "Whose account it is" and
      "Signing out". Mutation: signing out waits for the server before it deletes anything.
- [ ] 5.2 Update the use cases of Settings in the playground, and add "Changing their mind" with
      the question. Verify: the approved pictures look like prototype.md, also with a long
      address and large letters.

## 6. Checks and review

- [ ] 6.1 Run `pnpm nx affected -t lint test build`, `pnpm nx run identity:integration`,
      `pnpm exec openspec validate add-android-sign-in --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all pass.
- [ ] 6.2 Go through every scenario on a phone, in a release build: a password, a new account
      with its email in Mailpit, a new password on the computer, no connection, signing out.
      Verify: each does what the spec says, and neither `adb logcat` nor identity's log contains
      a token, a code or a password.
- [ ] 6.3 Run `openspec-verify-change add-android-sign-in` and ask the change-reviewer subagent to
      review `add-android-sign-in`; fix or record every finding. Verify: no unresolved blocker
      or critical finding.

## Workflow follow-up

- Archive `add-app-shell` before this change, which modifies one of its requirements.
- When archiving, add the app to the diagram in `docs/architecture/overview.md`.
