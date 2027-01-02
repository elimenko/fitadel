# Design

## Context

`identity` renders its pages and emails with React on the server, without a script in the
browser except on the pages behind emailed links. All words are English and stand where they are
used: in the components, in four controllers, in the pages that replace the engine's own, and
in the emails.

The app opens the sign-in page with `ui_locales`, the standard parameter for the language of
such pages, and puts its own language there, not the phone's. `identity` ignores it so far. The
spec is `identity/language`; the texts are in [prototype/words.md](prototype/words.md).

What this design relies on was tried:

- Our version of the engine, in memory, keeps `ui_locales` through every step of a sign-in, and
  hands it to its error page and to the question before signing out. It doesn't know it on a
  page that is opened after the sign-in has expired, nor on the page after signing out.
- The gateway compares only the path: `/verify-email?lang=ru` reaches `identity`, and the limit
  for forms works for it (19 of 40 requests at once were refused).

## Diagrams

No component, connection or table changes. The screens are in [prototype.md](prototype.md).

How the language gets from the app to the pages, the email and the page behind its link, for a
new account (the gateway forwards everything unchanged):

```mermaid
sequenceDiagram
    autonumber
    participant A as App
    participant B as Browser
    participant I as identity
    participant M as Inbox
    participant O as Browser on any device

    A->>B: open /oidc/auth with ui_locales=ru
    B->>I: GET /oidc/auth
    I->>I: keep ui_locales with this sign-in
    I-->>B: 303 to /interaction/uid
    B->>I: GET /interaction/uid with Accept-Language
    alt the pages speak the app's language
        I-->>B: page in Russian
    else no language given, or one they don't speak
        I-->>B: page in the first of the browser's languages they speak, or in English
    else the sign-in has expired
        I-->>B: 400, "start again", chosen by the browser's languages
    end
    B->>I: POST /interaction/uid/register
    I-)M: email in Russian, with a link to /verify-email?lang=ru
    I-->>B: "Check your email" in Russian
    M->>O: open the link
    O->>I: GET /verify-email?lang=ru, the token stays in the browser
    I-->>O: page in Russian
    O->>I: POST /verify-email?lang=ru with the token
    I-->>O: "Email confirmed" in Russian
```

A new password goes the same way, with `/reset-password`.

## Goals / Non-Goals

**Goals:**

- One place decides the language. Everything else is told.
- A text that is missing in one language stops the build, not a person.

**Non-Goals:**

- A third language. It would be one more file of words and its letters in the two fonts; the
  README says how.

## Decisions

### 1. The app's language, then the link's, then the browser's, then English

One function takes these in order and returns the first language that the pages speak. Only the
first part of a language counts, so `ru-BY` is Russian. The app picks from the phone's languages
in the same way.

The pages of a sign-in read `ui_locales` from the sign-in that the engine keeps, at every step,
so no address and no form has to carry it. The pages behind emailed links read `lang` (decision
2). Where neither is known, the browser's `Accept-Language` decides.

- _Only the browser's language_ is wrong for whoever chose another one in the app.
- _A cookie_ would be a second memory that can contradict the first, and an emailed link often
  opens in another browser.

### 2. An emailed link says its language in the query

`/verify-email?lang=ru#token=…`: the token stays behind the `#`, which a browser never sends.
The form on that page goes to the same address, so the page that follows is in the same
language. The script that removes the token from the address leaves the query there, so
reloading the page doesn't change its language.

Links that were sent before have no `lang`: their pages are in the browser's language.

- _Remembering the language with the registration_ doesn't help: when the page is opened, the
  server doesn't get the token, so it can't know which registration it belongs to.
- _The browser's language_ would put an English page behind a Russian email.

### 3. The words are TypeScript: one object per language, compared by the compiler

The English object gives the shape, and the Russian one has to have it: a missing text, or one
that takes other values, doesn't compile. A text with a value is a function; one with an address
in bold returns React elements. The keys name places, not English words, because one "Sign in"
needs three Russian texts.

All words move there, also those in the controllers, which then only say what happened. A test
renders every page and email in Russian and fails on Latin letters, except in names. So it finds
a text that somebody left in a component.

- _i18next or FormatJS_ are made for many languages and for translators with tools of their own.
  Here they would add a package to the service that handles passwords, and find a missing text
  only while running.
- _Sharing the app's translations_: only a handful of the texts are the same, and the app's
  generator writes Dart.

### 4. A page gets its language where it is rendered, and can't do without

Every page passes through one function that adds its headers. It gets the language as an argument
that can't be left out, and hands it to the components through React's context. The page's own
`lang` comes from there as well: screen readers choose the voice by it, and browsers divide
words by it. The functions that write emails, and the services that send them, take the language
as an argument in the same way.

- _Handing the words from component to component_ does the same with more text.

### 5. Numbers with their words come from `Intl`

`Intl.RelativeTimeFormat` turns 1, 2 and 5 minutes into "через 1 минуту", "через 2 минуты" and
"через 5 минут", and `Intl.NumberFormat` writes "24 часа" and "30 минут". Both are part of Node,
with the rules of every language, and give the same English as today.

### 6. Google's pages choose their language themselves

Google has a parameter for it (`hl`). Without it, Google
[takes](https://developers.google.com/identity/openid-connect/openid-connect) the language of the
person's Google account or browser, and that is the better source: with a phone in Polish, our
pages are in English because they don't speak Polish, but Google does.

### 7. The language isn't stored with the account

Today every email is asked for on a page, and the page has a language. Storing one would add
personal data and a question: which language counts when two devices differ? The first email that
Fitadel sends on its own will need an answer.

## Security

- **Access control:** no route is added and nobody's data is read. The pages stay public, as
  sign-in pages have to be.
- **Authentication and tokens:** no new token, client or flow. The token of an emailed link stays
  behind the `#`; a test reads the link and finds only the language in its query. The language
  comes from the request, never from an account, so neither a page nor an email tells whether an
  address has one.
- **Input validation:** `ui_locales`, `lang` and `Accept-Language` come from outside. Our code
  only compares them with the list of languages; what they contain is never shown or put into a
  link. An unknown language counts as nothing, and so does a `ui_locales` or `lang` of more than
  100 characters, or a `lang` that is there twice. The engine refuses a request with two
  `ui_locales`, and keeps a single one as it was sent, with the rest of the sign-in, until that is
  over. It did so before this change.
- **Injection:** React escapes every value, as before. Texts with an address in bold are
  elements, not HTML in a string. The test with a name full of HTML runs for both languages.
- **API behavior:** not applicable: pages, no API, and no more work per request.
- **Errors and logging:** addresses in the request log can now end in `?lang=ru`, which says
  nothing about a person. What the log itself says stays English.
- **Data protection:** nothing new is stored.
- **Configuration and secrets:** no new variable and no new package.
- **Communication between services:** no change.
- **Cryptography:** not applicable.

## Risks / Trade-offs

- [The browser's own messages, such as the one about an empty field, are in the browser's
  language, so they can differ from the page] → They come before anything is sent, and only for
  what the browser checks itself. Switching them off would cost a round trip for every mistake.
- [The page that asks people to start again follows the browser, not the app] → It comes when the
  sign-in isn't found any more, and with it what the app said. Only when somebody has signed in or
  out meanwhile in the same browser does the engine still know the language. Looking there would
  take a query for every broken request, for a page that few people ever see. It differs only for
  whoever chose another language in the app than on the phone.
- [One page of the engine stays as it is, in English] → It comes when somebody signs in where the
  browser still knows another person, and when nobody is left to sign out. It is blank and sends
  itself on, so people see at most its title, "Submitting Callback"; only a browser without
  JavaScript shows more. The engine has no setting for it. A page of our own would mean rewriting
  the engine's answer, so it would be a change of its own.
- [No test in CI measures whether the words fit] → A script measured them in a browser for this
  change (prototype.md, States) and does it again after the build. Later texts need the same
  look.
- [Dividing Russian words was tried in Chrome on a Mac, not on Android] → A browser that can't do
  it breaks a long word at the edge, without a hyphen. It stays readable. The same happens where
  only the letters are larger and not the whole page, as in the browser inside other Android apps:
  the rule for hyphens goes by the width of the screen and doesn't notice. To be looked at in the
  next round on a phone.
- Cost, failures, scaling: as before. The words are part of the program, and a page needs no
  further query or request.

## Migration Plan

Only `identity` is deployed. Emails that wait to be sent go out as they were written, and links
that are already in somebody's inbox keep working. Going back means reverting the commits: the
version of today ignores `ui_locales` and `lang` (tried).
