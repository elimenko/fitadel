# ADR-0018: Sign in to the Android app through the phone's browser

- **Status:** Accepted
- **Date:** 2026-12-30

## Context

`identity` already has pages for signing in with a password or with Google, for new accounts
and for forgotten passwords ([ADR-0008](0008-oidc-provider.md)). The app has to get its tokens
through them. An app differs from a website in three ways:

- It can't keep a secret. Whatever is inside it can be read, so any program can present our
  client id as its own.
- Its return address isn't exclusive. Every app on the phone can register for the same private
  address, such as `app.fitadel:/…`.
- It shares the browser with all other apps, including the sign-ins the browser remembers.

For this situation, [RFC 8252](https://www.rfc-editor.org/rfc/rfc8252) asks for the phone's
browser instead of a page inside the app. A return address that Android checks, an App Link,
needs a domain of our own. We planned one for this client, but the domain comes in Phase 6 and
the link in Phase 8. Steps 6 to 8 of Phase 5 load a person's own data, so signing in can't
wait for it.

## Considered options

1. **The phone's browser, with `flutter_web_auth_2` to open it and the Dart team's `oauth2` for
   the protocol.**
   - Pros: every way to sign in works from the first day, and the app never sees a password; in
     an [Auth Tab](https://developer.chrome.com/docs/android/custom-tabs/guide-auth-tab) (Chrome
     137 and later) the answer goes only to the app that opened it; both packages are small and
     can be replaced one by one.
   - Cons: `flutter_web_auth_2` is a community package with open reports on some phones; checking
     the ID token, storing the tokens and ending a sign-in are ours to write and test.
2. **The phone's browser, with `flutter_appauth`,** which wraps AppAuth.
   - Pros: one package for the whole flow, checks included.
   - Cons: AppAuth for Android had its last release in December 2021 and
     [doesn't support Auth Tabs](https://github.com/openid/AppAuth-Android/issues/1146), so the
     answer always takes the way that other apps can register for; the protocol runs in native
     code, which our tests can't reach without a phone.
3. **Our own screens in the app,** which send the password to `identity`.
   - Pros: nobody leaves the app, and it looks like the rest.
   - Cons: every way to sign in is built and secured twice; the app handles passwords; the OAuth
     grant for this must not be used any more
     ([RFC 9700, section 2.4](https://www.rfc-editor.org/rfc/rfc9700#section-2.4)).

## Decision

We will open `identity`'s pages in the phone's browser with **`flutter_web_auth_2` and let
`oauth2` do the protocol**, because people get every way to sign in at once, the app never sees
a password, and each part can be replaced on its own.

- **The app is the public client `fitadel-android`,** with PKCE and without a secret.
- **It returns to `app.fitadel:/signed-in`** until an App Link replaces it.
- **`identity` asks for every sign-in of this client,** even when the browser is signed in. A
  private address doesn't prove which app is asking, and
  [RFC 8252, section 8.6](https://www.rfc-editor.org/rfc/rfc8252#section-8.6) tells servers not
  to let such a client in silently. We tried it: without this rule, another app with our client
  id got working tokens, and no page appeared.

Two other protections were weighed. Tokens bound to a key on the phone (DPoP) make a copied
token useless, but the gateway and every service would have to check them. A private browser
session for each sign-in doesn't help, because the other app chooses its own kind of session.

## Consequences

**Positive**

- New ways to sign in, such as passkeys, appear on the pages and need no new version of the app.
- An intercepted code is useless without the app's `code_verifier`.
- The protocol can be tested without a phone.

**Negative**

- People leave the app for a moment, and sign in again each time, even if the browser knows
  them. A sign-in ends only after 90 days without use or after a year, so this is rare.
- Whoever signs in on a page that another app opened in our name lets that app in. Only a return
  address on our own domain prevents this.
- RFC 8252 wants a private address to be named after a domain we control, read backwards. Ours
  stands for `fitadel.app`, which we haven't registered. Android doesn't check this, so owning
  the domain alone wouldn't keep other apps from using the address.
- On some phones an Auth Tab never delivers its answer. The app then uses an ordinary browser
  tab for the next try.

**Follow-ups**

- Phase 6: register a domain. With `fitadel.app` the private address stays as it is. With
  another one it gets a new name, and `identity` accepts both while old versions are in use.
- Phase 8: an App Link as the return address, such as `https://fitadel.app/signed-in`. Android
  and the browser check that it belongs to our app. Then decide whether the rule that always
  asks is still needed.
- Phase 5, Step 9: what signing out means for the browser, which stays signed in.
