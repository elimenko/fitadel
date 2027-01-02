# Proposal

## Why

Whoever uses the app in Russian presses «Войти» and lands on English pages, and the emails
that follow are English too. These are the pages that ask for a password, so it's the wrong
place to guess what a sentence means.

Roadmap, Phase 5: the rest of "English and Russian localization". This is the last of three
changes in Step 5, after `add-app-shell` and `add-android-sign-in`.

## What Changes

- **All sign-in pages speak Russian**, with their messages: signing in, a new account, a new
  password, errors, and signing out in the browser.
- **They are in the language of the app** that opens them. The app already says it. A browser
  that comes without a language gets the first of its own that the pages speak, or English.
- **Emails are in the language of the page** on which they were asked for, and the pages behind
  their links in the language of the email, on every device.
- **Long words stay on the screen** of a small phone with large letters. Russian words are
  longer: with letters twice as large, some titles would run past the edge (tried).

The English texts stay as they are, word for word.

Non-goals:

- Showing the password while typing it. That needs a script on the page where people type their
  password, so it would be a change of its own.
- A choice of language on the pages: they follow the app.
- Remembering in the account which language a person speaks. Every email is asked for on a
  page, and a page has a language.
- Google's own pages: Google knows its people's language better than we do (design.md,
  decision 6).
- A new look for the emails: they stay as plain as they are, until before the public launch.
- Answers that aren't pages: the gateway's when there are too many requests at once or
  `identity` is down, and `identity`'s own to an unknown address or after a failure inside.
  They are short technical texts, in English for everyone.

## Assumptions

Choices made while writing this change, to be confirmed in review:

- The language of the app counts more than the browser's (spec: The language of the app).
- An email is in the language of the page, not of its reader: whoever types someone else's
  address on a Russian page sends that person a Russian email (spec: Emails in the language of
  the page).
- Under an error of the provider, the technical line stays English, because it is for whoever
  looks into the error (spec: English and Russian).
- Google's button has the words that Google itself uses in Russian, «Вход с аккаунтом Google»
  (prototype/words.md).
- The Russian texts, which say «вы» as the app does (prototype/words.md).
- With this change, the roadmap's "English and Russian localization" is done: from here on,
  every new page brings its words in both languages, as the spec `app/language` asks.

## Capabilities

### New Capabilities

- `identity/language`: in which language people see the sign-in pages and get Fitadel's emails.

### Modified Capabilities

None. `app/language` is about what the app itself says.

## Impact

- `apps/services/identity`: the words of pages and emails in both languages, the rule that picks
  one, the language in emailed links, one rule in the stylesheet, tests, and its README.
- The page on [authentication](../../../../docs/architecture/authentication.md): how the language
  gets from the app to the pages and the emails.
- No change to the app, the gateway or a database, and no new package.
