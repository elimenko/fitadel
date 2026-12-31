# Authentication and authorization

Fitadel runs its own OpenID Provider, the `identity` service
([ADR-0008](../adr/0008-oidc-provider.md)). Every app and service trusts that one issuer.
External identity providers such as Google sit behind it, so their tokens never reach
Fitadel's APIs.

> **Status:** in use. People sign in with a password or with Google since Phase 2, and the
> services and the gateway check their tokens. The Android app is a client since Phase 5,
> Step 5; the web app becomes one in Step 9.

## Components

| Component       | Role                                                                                                        | Implemented in  |
| --------------- | ----------------------------------------------------------------------------------------------------------- | --------------- |
| `identity`      | OpenID Provider: accounts, login screens, authorization codes, tokens, JWKS                                 | Phase 2, Step 2 |
| `catalog`       | Resource server: verifies access tokens, maps claims to a `Viewer`, applies ownership and contributor rules | Phase 2, Step 3 |
| `diary`         | Resource server: every route needs a token; a user sees only their own goals and entries                    | Phase 3, Step 2 |
| Gateway (Envoy) | Edge: routing, coarse token verification, rate limiting                                                     | Phase 2, Step 4 |
| Google          | External identity provider, federated by `identity`                                                         | Phase 2, Step 5 |

## Clients

| Client            | Type                     | Redirect URI                              | Used by                                                                                                   | Phase |
| ----------------- | ------------------------ | ----------------------------------------- | --------------------------------------------------------------------------------------------------------- | ----- |
| `fitadel-dev`     | Public, PKCE             | Loopback, `http://127.0.0.1:<port>/`      | Local tools and manual testing, never in production                                                       | 2     |
| `fitadel-android` | Public, PKCE             | Private address, `app.fitadel:/signed-in` | Android app, through the phone's browser ([ADR-0018](../adr/0018-android-sign-in-through-the-browser.md)) | 5     |
| `fitadel-web`     | Confidential (BFF), PKCE | Web app callback                          | Web app (planned)                                                                                         | 5     |

`identity` asks for every sign-in of `fitadel-android`, even in a browser that is signed in:
every app on the phone can use its client id and its private address, so these don't prove
who is asking. An App Link on our own domain will (Phase 8).

## Tokens

| Token         | Audience   | Format                                  | Lifetime                                                                       | Checked by           |
| ------------- | ---------- | --------------------------------------- | ------------------------------------------------------------------------------ | -------------------- |
| ID token      | The client | JWT                                     | Short                                                                          | The client only      |
| Access token  | The API    | JWT, `typ: at+jwt`, ES256               | About 10 minutes                                                               | Gateway and services |
| Refresh token | `identity` | Opaque; `identity` stores only its hash | 14 days, for the Android app 90; rotated on every use; reuse revokes the grant | `identity` only      |

A renewal brings a new refresh token, and its days are counted anew. The grant behind it, the
sign-in itself, doesn't get longer: it ends after 14 days, for the Android app after a year.

ID tokens tell the client who signed in and are never sent to an API. Access tokens are
verified locally against `identity`'s JWKS, cached and looked up by `kid`.

## From token to `Viewer`

Services verify the signature, the `alg` allowlist, `iss`, `aud`, `exp` and `typ`, then
map the claims:

| Claim   | `Viewer` field | Notes                                              |
| ------- | -------------- | -------------------------------------------------- |
| `sub`   | `id`           | Fitadel's user ID, stable across sign-in methods   |
| `roles` | `roles`        | e.g. `contributor`, allowed to create public foods |

Role changes take effect when the access token is next refreshed.

Services do this with [`@fitadel/auth`](../../libs/services/auth): a guard on every
route that requires a token unless the route is marked `@Public()`. A token that is sent
is verified even on a public route, so a broken token is never mistaken for
"anonymous". Expired tokens get `error_description="The access token expired"`, so
clients know to refresh; unreachable keys answer `503`, not `401`.

## At the gateway

Clients reach everything through one origin, the Envoy gateway
([ADR-0009](../adr/0009-envoy-api-gateway.md),
[tools/gateway/envoy.yaml](../../tools/gateway/envoy.yaml)); locally
`http://localhost:8080`. The issuer is the gateway's URL, `http://localhost:8080/oidc`.

| Path                                                          | Goes to               | Token at the edge            |
| ------------------------------------------------------------- | --------------------- | ---------------------------- |
| `/oidc/`, `/interaction/`, `/verify-email`, `/reset-password` | `identity`            | none (sign-in happens here)  |
| `GET /api/catalog/v1/foods` and below                         | `catalog`, as `/v1/…` | optional, verified when sent |
| anything else under `/api/` (all of `/api/diary/`)            | the service           | required                     |
| anything else (health checks included)                        | nothing: `404`        | —                            |

- **Default-deny.** A public endpoint needs `@Public()` in the service and an entry in
  the gateway's list. A missing gateway entry answers `401`; a missing guard is still
  closed at the edge. Each API service has a test that every other route refuses
  requests without a token.
- **Keys** come from `identity`'s JWKS, cached for 5 minutes. After an emergency key
  rotation, the gateway accepts tokens signed with the old key until its cache expires
  or it restarts, like the services.
- **The `Authorization` header is forwarded,** so services verify the token again.
- **Client IPs.** The gateway drops any `X-Forwarded-For` a client sends and sets its
  own; `identity` trusts exactly that one hop (`TRUST_PROXY_HOPS=1`) for its per-IP
  limits.
- **Rate limits.** Credential form posts (sign-in, registration, password reset, email
  confirmation) share one bucket of 10 per second with bursts of 20: a flood gets `429`
  with `x-rate-limited-by: gateway`. Per-IP and per-email limits stay in `identity`.

## Sign-in flow (`fitadel-dev`)

```mermaid
sequenceDiagram
    autonumber
    actor D as Developer
    participant T as fitadel-dev tool
    participant B as Browser
    participant I as identity
    participant G as Gateway (Envoy)
    participant C as catalog

    T->>T: code_verifier, code_challenge, state, nonce<br/>listen on 127.0.0.1:<port>
    T->>B: open /authorize?client_id=fitadel-dev,<br/>redirect_uri=http://127.0.0.1:<port>/, code_challenge
    B->>I: GET /authorize
    alt no session at identity
        I-->>B: login screen
        D->>B: email and password
        B->>I: POST login
        I->>I: verify password hash, load roles
    end
    I-->>B: 302 to the loopback redirect with code and state
    B->>T: GET /?code=...&state=...
    T->>T: check state
    T->>I: POST /token with code and code_verifier
    I-->>T: access token (aud = API), ID token, refresh token
    T->>G: POST /api/catalog/v1/foods with Authorization: Bearer
    G->>I: GET JWKS (cached)
    G->>G: verify signature, iss, aud, exp
    G->>C: forward as POST /v1/foods
    C->>C: verify the token again, map sub and roles to Viewer
    C-->>T: 201
```

For readability the diagram shows the browser and the tool talking to `identity`
directly; those requests pass through the gateway too, which forwards them unchanged.

## Sign-in flow (`fitadel-android`)

The app opens `identity`'s pages in the phone's browser and never sees a password. Its
requests pass through the gateway too, which forwards them unchanged.

The pages are in the app's language, which can differ from the phone's: the app sends it as
`ui_locales`, and `identity` keeps it with the sign-in. A client that sends none, such as
`fitadel-dev`, gets the browser's language. Emails are in the language of the page where they
were asked for, and their links carry it on (`?lang=`), because they often open on another
device.

```mermaid
sequenceDiagram
    autonumber
    actor P as Person
    participant A as App
    participant B as Browser
    participant I as identity

    P->>A: Sign in
    A->>A: code_verifier, code_challenge, state, nonce
    A->>B: open /oidc/auth?client_id=fitadel-android,<br/>redirect_uri=app.fitadel:/signed-in, code_challenge, ui_locales
    B->>I: GET /oidc/auth
    I-->>B: sign-in page in the app's language,<br/>even if this browser is signed in
    P->>B: password, Google, or a new account
    B->>I: POST the form
    I-->>B: 303 app.fitadel:/signed-in?code=...&state=...
    B-->>A: this address
    A->>A: check state
    A->>I: POST /oidc/token with code and code_verifier
    I-->>A: access token (aud = API), ID token, refresh token
    A->>A: check iss, aud, exp and nonce of the ID token,<br/>store the refresh token, encrypted
    loop each time the app opens, and when a request needs an access token and the last one has expired
        A->>I: POST /oidc/token with the refresh token
        alt the sign-in is valid
            I-->>A: access token, new refresh token
        else it ended: too old, a new password, a token used twice
            I-->>A: 400 invalid_grant
            A-->>P: welcome page, "You've been signed out"
        end
    end
    P->>A: Sign out
    A->>A: delete the tokens
    A->>I: POST /oidc/token/revocation with the refresh token
    I->>I: end the grant and all of its tokens
```

After signing out:

- **An access token that was handed out before works until it expires,** within 10 minutes:
  services check tokens without asking `identity`. The app forgets it at once.
- **The browser is still signed in to `identity`,** for up to 14 days. The app gets nothing
  from that, because this client always asks.
- **Without a connection,** only the phone forgets the sign-in. `identity` ends it when its
  refresh token expires, and nobody holds that token any more.

## Trust boundaries

- Services trust only Fitadel's issuer. A Google token is never accepted by an API.
- The gateway replaces any `X-Forwarded-For` a client sends, and services trust only
  the one hop it adds. A service port reachable without the gateway would let clients
  skip its checks and choose their own IP, so in production only the gateway reaches
  the services.
- Services verify tokens themselves even behind the gateway, because
  service-to-service calls don't pass through it.
- Ownership and contributor rules live in the services, not at the gateway.

## Accounts and federation (Phase 2, Step 5)

A user can have several sign-in identities, each keyed by issuer and subject, never by
email. `identity` is a client of Google: it validates Google's ID token, finds or creates
the Fitadel user, and then issues Fitadel's own tokens. A Google identity is linked to an
existing account only after the user proves they own that account by signing in to
it, never because the emails match: a verified email proves someone read the inbox,
not that they created the account (pre-account takeover).

| Google identity | Account with Google's email | Result                                                      |
| --------------- | --------------------------- | ----------------------------------------------------------- |
| linked          | —                           | signed in                                                   |
| not linked      | none                        | new account (email verified by Google, no password), linked |
| not linked      | exists                      | the account's password once, then linked                    |

```mermaid
sequenceDiagram
    autonumber
    participant B as Browser
    participant I as identity
    participant G as Google

    Note over B,I: on identity's sign-in page, inside an interaction
    B->>I: POST /interaction/<uid>/google
    I->>I: store the attempt: hash of state, PKCE verifier, nonce
    I-->>B: 303 to Google with state, nonce, code_challenge<br/>+ state cookie for the callback path
    B->>G: sign in, consent
    G-->>B: 302 to /interaction/google/callback?code&state
    B->>I: GET callback (state cookie)
    I->>I: state matches the cookie, then delete the attempt (works once)
    I->>G: POST /token with code and code_verifier
    G-->>I: ID token
    I->>I: verify signature, iss, aud, exp, nonce<br/>(iss, sub) → account: linked, new, or needs a link
    I-->>B: 303 to /interaction/<uid>/google
    B->>I: GET (interaction cookie)
    I-->>B: finish the interaction as after a password,<br/>or "Connect Google" asking for the password
```

Google's tokens stay inside `identity`; clients and APIs only ever see Fitadel's.
Details: [the identity README](../../apps/services/identity/README.md#sign-in-with-google).
