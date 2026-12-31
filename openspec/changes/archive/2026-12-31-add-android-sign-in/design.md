# Design

## Context

`identity` is a complete OpenID Provider
([authentication](../../../../docs/architecture/authentication.md)): authorization code with
PKCE, refresh tokens that change on every use, pages for signing in, registering and
resetting a password. Its only client is `fitadel-dev`, which exists outside production.
`add-app-shell` gives the app its pages, settings and routes.

ADR-0018 decides how the app and the browser work together: the system's browser shows the
pages, the way back is a private address our app registers for (`app.fitadel:/signed-in`), and
`identity` asks for every sign-in. The verified App Link that the page on authentication
planned needs a domain, so it stays in Phase 8. The record's text is reviewed together with
this change and committed before the code that depends on it.

What this design relies on was tried against our version of the engine, in memory: the whole
flow with the packages below, a second app that uses our client id, lifetimes per client,
revocation, and a refresh token used twice. Not tried yet: the browser on a real phone with
the local stack. That is the first task.

## Diagrams

Entity-relationship: no table changes. The screens are in [prototype.md](prototype.md).

Components:

```mermaid
flowchart LR
  subgraph phone [Android phone]
    app(["Fitadel app<br/>(new)"])
    browser([Browser: sign-in pages])
  end

  gateway[Envoy gateway<br/>routing, token check, rate limit]
  identity["identity<br/>OpenID Provider (changed)"]
  identityDb[(identity)]

  app -->|"opens /oidc/auth in an Auth Tab (new)"| browser
  browser -->|"app.fitadel:/signed-in with a code (new)"| app
  browser -->|HTTP /oidc, /interaction| gateway
  app -->|"HTTP /oidc/token, /oidc/token/revocation (new)"| gateway
  gateway -->|HTTP /oidc, /interaction| identity
  identity -->|SQL| identityDb

  classDef new fill:#d9f2d9,stroke:#2e7d32,color:#000
  classDef changed fill:#fff3c4,stroke:#b7791f,color:#000
  class app new
  class identity changed
```

Signing in (requests to identity pass through the gateway, which forwards them unchanged):

```mermaid
sequenceDiagram
    autonumber
    actor P as Person
    participant A as App
    participant B as Browser
    participant I as identity

    P->>A: Sign in
    A->>I: does it answer?
    A->>A: code_verifier, state, nonce
    A->>B: open /oidc/auth with client_id, redirect_uri,<br/>code_challenge, state, nonce, ui_locales
    B->>I: GET /oidc/auth
    I-->>B: sign-in page, even if this browser is signed in
    P->>B: password, Google, or a new account
    alt signed in
        B->>I: POST the form
        I-->>B: 303 app.fitadel:/signed-in?code&state
        B-->>A: this address (an Auth Tab gives it only to the app that opened it)
        A->>A: is it our state?
        A->>I: POST /oidc/token with code and code_verifier
        I-->>A: ID token, access token, refresh token
        A->>A: check iss, aud, exp and nonce of the ID token
        A->>A: store refresh token and email, encrypted
        A-->>P: Diary
    else tab closed, or "Cancel" on the page (access_denied)
        B-->>A: closed, or error=access_denied
        A-->>P: welcome page, no message
    else no connection
        A-->>P: "Can't reach Fitadel"
    else another state, a failed check, any other error
        A-->>P: "The sign-in didn't work"
    end
```

Opening the app, and renewing the sign-in. Coming back to the app begins with the renewal:

```mermaid
sequenceDiagram
    autonumber
    participant A as App
    participant S as Encrypted storage
    participant I as identity

    A->>S: read refresh token and email
    alt nothing there, or not readable
        A->>A: welcome page
    else signed in
        A->>A: Diary at once, without waiting for the server
        A->>I: POST /oidc/token with the refresh token
        alt renewed
            I->>I: mark this refresh token as used
            I-->>A: access token, new refresh token
            A->>S: store the new refresh token first
            A->>A: then use the access token
        else invalid_grant: expired, ended elsewhere, or used before
            I-->>A: 400 invalid_grant
            A->>S: delete the sign-in
            A->>A: welcome page, "You've been signed out"
        else no connection, or any other answer
            A->>A: stay signed in, ask again when a token is needed
        end
    end
```

The states of the app:

```mermaid
stateDiagram-v2
    [*] --> SignedOut: nothing stored, or not readable
    [*] --> SignedIn: a sign-in is stored
    SignedOut --> SigningIn: "Sign in" pressed
    SigningIn --> SignedOut: closed, cancelled or failed
    SigningIn --> SignedIn: tokens checked and stored
    SignedIn --> SignedIn: renewed, or no connection
    SignedIn --> SignedOut: invalid_grant
    SignedIn --> SignedOut: signing out confirmed
```

## Goals / Non-Goals

**Goals:**

- Steps 6 to 8 ask one place for a valid access token and never see a refresh token.
- Every rule of the protocol is tested without a phone, a browser or a server.

**Non-Goals:**

- Support for other providers or issuers in the app.
- iOS. The packages support it, but nothing here is tried there.

## Decisions

### 1. The protocol comes from the Dart team's `oauth2`, the browser from `flutter_web_auth_2`

`oauth2` builds the request with PKCE, compares `state`, exchanges the code and renews
tokens. Around it, four small things are ours: `nonce` and the claims of the ID token, the
revocation request, the storage, and the rules of decision 5. The browser is behind an
interface of our own with one method, so tests put a fake there and the package can be
replaced in one file.

The browser shows the pages in an Auth Tab, or in an ordinary Custom Tab if it's too old for
one. If a tab comes back without an answer, the next try uses an ordinary one, because on some
phones an Auth Tab never delivers its answer (see Risks). Whoever closed it on purpose sees no
difference.

- _The package's own HTTP client_, which renews tokens by itself, isn't used: it doesn't wait
  until the new refresh token is stored. If Android ends the app in between, the next start
  sends a token that was used already, and the person is signed out.
- Other packages: see ADR-0018.

### 2. `identity` asks for every sign-in of this client

A rule in the engine's login policy requires a fresh sign-in for `fitadel-android`, whatever
the request says. The app also sends `prompt=login consent`: without `consent`, the engine
silently leaves out the refresh token when `prompt` is present.

- _Relying on the request alone_ protects nothing: the other app writes its own request. Tried
  without the rule, it got working tokens while the browser was signed in, and nobody saw a
  page.

### 3. What the phone keeps

| What          | Where                                         | Why                                         |
| ------------- | --------------------------------------------- | ------------------------------------------- |
| Refresh token | encrypted, with a key from Android's Keystore | it is the sign-in                           |
| Email address | with it                                       | Settings show it, also without a connection |
| Access token  | memory only                                   | valid for 10 minutes, quickly fetched again |
| ID token      | nowhere                                       | its claims are read once, when signing in   |

Android's backup is switched off for the whole app, and so is copying its data to a new phone,
which [needs a rule of its own](https://developer.android.com/identity/data/autobackup) since
Android 12. Theme, background and language aren't copied either: three taps on a new phone.

- _Leaving out only the file with the sign-in_ depends on a name the package chooses. If it
  ever changes, the rule stops working and nothing shows it.

### 4. A sign-in ends after 90 days without use, and after a year in any case

For this client, `identity` gives refresh tokens 90 days, counted anew with every renewal, and
the grant behind them 365 days. Other clients keep 14 days. Every sign-in gets a grant of its
own, also from a browser that was signed in before, so that each has its full year. An
earlier grant of that browser doesn't count for anything: the engine would only ask for what
it lacks, and send the browser in circles once the app asks for one more scope.

- _14 days, as for the others_ would sign people out after a holiday, and they'd stop
  opening the app.
- _No limit in any case_ is common for apps, but then a stolen refresh token that keeps being
  renewed never ends by itself.

### 5. Renewing: one at a time, stored before used, no second chance

A refresh token works once. Using it again looks like theft, so `identity` ends the whole
sign-in. The app therefore renews once at a time, everyone who needs a token waits for the
same answer, and it stores the new refresh token before it uses the new access token. A
renewal that finishes after signing out stores nothing.

Whoever waits for a token gives up after 30 seconds. The renewal goes on for two minutes,
because its answer holds the only token that still works. Then the request is stopped, or the
phone could send it later, after the next one.

In some cases the phone still keeps a used token, and the person has to sign in again:

- The answer doesn't arrive: the connection breaks after `identity` has renewed, or the app is
  closed before the answer is there, for example swiped away right after opening.
- `identity` fails after it has marked the old token as used.
- The phone can't store the new token, or the app crashes in the moment after storing: Android
  writes to the disk a little later.

- _A grace period_, in which the old token still works for some seconds, is what some
  providers offer. It also gives a thief these seconds, and the engine has no setting for it.
  `identity` logs each used token that comes back, with its client, so we can count first.
- _Tokens bound to a key on the phone (DPoP)_ make a copied token useless and would allow
  tokens that don't change. They need a check at the gateway and in every service: more than
  this step. Noted in ADR-0018.

### 6. Opening the app doesn't wait for the server

Whoever has a stored sign-in sees the Diary at once, and the app renews in the background. It
does so each time it opens, also when it only comes back to the front with an access token that
is still good: that one works for up to 10 minutes after a new password, so it doesn't tell
whether the sign-in has ended.

Only the answer `invalid_grant` ends a sign-in. A missing connection, an error of the server
or the page of a hotel's Wi-Fi doesn't.

### 7. The app looks whether `identity` answers before it opens the browser

One small request, `/oidc/.well-known/openid-configuration`, with ten seconds of patience.
Without it, people without a connection would see an error page of the browser, and the app
would never learn why they came back.

The addresses for signing in, tokens and revocation are written down in the app instead of
read from this document: they are ours, and renewing then needs one request, not two.

### 8. Signing out works in the app first, then on the server

The app deletes what it has stored, shows the welcome page, and then asks `identity` to end
the sign-in ([RFC 7009](https://www.rfc-editor.org/rfc/rfc7009)), which ends the grant and every
token of it. Without a connection only the first half happens: the server's half runs out
after 90 days, and nobody holds a token for it. If a renewal is under way at that moment, the
app may send the token that was just used: that ends the grant as well (tried).

- _Ending the browser's sign-in too_ would open the browser once more, only to close it.

### 9. One address, given when the app is built

`--dart-define=FITADEL_URL=…`, by default `http://localhost:8080`. A phone reaches the local
stack through `adb reverse tcp:8080 tcp:8080`, so the issuer is the same on the computer and
on the phone. The app refuses to start with an address that is neither `https` nor
`localhost`.

## Security

- **Access control:** the app shows one person's email, from the ID token it received itself.
  No route that reads a user's data is added. Revocation only accepts a token from the client
  it was issued to; the test "doesn't revoke another client's token" proves it.
- **Authentication and tokens:** a new client and a new flow, so ADR-0018. PKCE, `state` and
  `nonce` for every sign-in; refresh tokens change on every use, and using one twice ends the
  sign-in; the return address is compared character by character. Integration tests prove
  that a signed-in browser is asked again whatever `prompt` says, and that `prompt=none` gets
  an error instead of a code. The review found two older gaps in `identity`, closed here with
  tests: a sign-in begun with the old password, or already at Google, survived a password
  reset, and next to the hashes, the database held codes and refresh tokens in clear.
- **Input validation:** what the browser and the token endpoint return is input: the app
  checks the state, the types and the claims before it stores anything.
- **Injection:** not applicable: no SQL and no HTML.
- **API behavior:** the revocation endpoint answers as RFC 7009 says: 200 for unknown tokens
  too, so it tells nobody which tokens exist.
- **Errors and logging:** the messages of `oauth2`'s exceptions contain the whole answer,
  tokens included. The app turns them into errors of its own at the only place that uses the
  package; a test feeds broken answers and looks for the token in every message and in the
  output. `identity`'s request log shows where an answer sends the browser. The answers that
  hold a code aren't in it, because `/oidc` is mounted in front of this log, but nothing
  guarded that: from now on the header is left out, like the cookies, and a test signs in and
  searches the log. Signing out is logged as information, so that it doesn't look like a token
  used twice. Not solved here: the code from Google is part of an address too, so `identity`
  and the gateway log it since Phase 2. It's useless without our secret; a small fix of its
  own.
- **Data protection:** new on the phone: the email address and the refresh token, encrypted,
  neither backed up nor copied to another phone, deleted when signing out and with the app.
- **Configuration and secrets:** the app has no secret: anything inside an app can be read. No
  new environment variable. `INTERNET` is the only new permission, granted without asking.
- **Communication between services:** no new connection between services.
- **Cryptography:** PKCE comes from `oauth2`, encryption from `flutter_secure_storage`, random
  values from Dart's `Random.secure()`. The app doesn't check the ID token's signature, which
  [OpenID Connect](https://openid.net/specs/openid-connect-core-1_0.html#IDTokenValidation)
  allows for a token that comes straight from the token endpoint over TLS.

## Risks / Trade-offs

- [The browser may behave differently on a real phone with `localhost`] → First task, before
  any other code. `flutter_web_auth_2` can use an ordinary Custom Tab instead.
- [`flutter_web_auth_2` is a community package with open reports] → It can be replaced in one
  file, and we can live with each of them:
  - On a Motorola phone, a security check of the maker turns every finished sign-in into
    "cancelled" ([#228](https://github.com/ThexXTURBOXx/flutter_web_auth_2/issues/228)). An
    ordinary Custom Tab works there, so the second try does (decision 1).
  - If Android ends the app while the browser is open, the answer is lost
    ([#227](https://github.com/ThexXTURBOXx/flutter_web_auth_2/pull/227)), most likely while
    someone looks for the email of a new account. They press "Sign in" again. A fix is waiting
    in the package.
  - On Android 10 with an old browser, the tab stays open after signing in, until someone
    closes it ([#229](https://github.com/ThexXTURBOXx/flutter_web_auth_2/issues/229)).
- [Another app can register for `app.fitadel` and use our client id] → Our code is useless to
  it without the `code_verifier`, and a sign-in of its own shows a page (decision 2). Whoever
  signs in on that page lets it in, though. Only a return address on a domain of our own closes
  this (Phase 8).
- [People type their password each time they sign in, even if the browser knows them] →
  Rare with 90 days; password managers fill it in, and Google is one tap.
- [A phone whose clock is more than 10 minutes ahead can't sign in, because the ID token looks
  expired to it] → Rare, since phones set their clock by themselves. The person only reads that
  the sign-in didn't work; the phone's log has the reason.
- [An older Android may open the app twice] → Somebody opens it with "Open" right after
  installing, goes to the sign-in page and comes back through the icon: a second welcome page
  could then lie on top of the sign-in page. Android 17 leads back to the sign-in page
  (tried), but Fitadel runs on Android 8 and later. The remedy is a few lines in
  `MainActivity`, which need an older Android to prove that they help (Phase 8).
- [No test runs the condition that leaves the sign-in out of the web version] → The tests
  don't run in a browser. Looked at in one; Step 9 brings the sign-in there.
- [An access token works for up to 10 minutes after signing out or a new password] → Known
  since Phase 2: services check tokens without asking `identity`. It only exists in the app's
  memory.
- [After signing out, the browser is still signed in to Fitadel, for up to 14 days] → Nothing
  uses it while this client always asks. It matters for the web version on a shared phone, so
  Step 9 decides it.
- Failure of `identity`: nobody can sign in, but whoever is signed in keeps using the app
  until the access token runs out.
- Scaling and cost: used refresh tokens stay in `oidc_payload` until they expire, to recognise
  a second use. With 90 days instead of 14 and ten renewals a day, that is about 900 small
  rows per person. Fine for years at our size; forgetting used tokens earlier is the way out.

## Migration Plan

`identity` first, then the app: the client and its rules change nothing for `fitadel-dev`. Its
migration adds one column to each of the two tables for a sign-in with Google, both with a
default, so the version before it goes on working.
Going back means reverting the commits; sign-ins of the app then end at their next renewal.
