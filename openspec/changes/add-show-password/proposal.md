# Proposal

## Why

Whoever types a password on the sign-in pages sees only dots. A capital letter that the phone's
keyboard put first stays unnoticed, and all the page can say is "That email and password don't
match". In the last round on a phone a sign-in failed, and nobody could see why.

NIST's rules for passwords
[recommend](https://pages.nist.gov/800-63-4/sp800-63b/authenticators/) a way to show what was
typed. No item of the roadmap; `translate-sign-in-pages` left it out as a change of its own.

## What Changes

- **A button in the password field shows what was typed** and hides it again: when signing in,
  when creating an account and when choosing a new password. In English and in Russian.
- **Every page starts with the password hidden.** Sending the form or leaving the page hides it
  again.
- **Only what a person typed can be shown,** not a saved password that the browser filled in.
  Otherwise anyone who holds an unlocked phone could read it with one press.
- **A shown password leaves nothing behind.** Chrome writes the text of ordinary fields to the
  disk, also that of a shown password (tried). The page prevents it.
- **Nothing corrects the password while it's typed:** no capital letters, no spelling.

The button needs a script, the first one on the page where people sign in. It is a few lines of
our own, and the pages go on refusing every other script (design.md, decision 1).

Non-goals:

- A second field to repeat the password. Seeing it does the same with less typing.
- Showing it in the app: the app never sees a password.
- Remembering that somebody likes to see their password.

## Assumptions

Choices made while writing this change; confirmed in review:

- An eye inside the field, not a word and not a checkbox (prototype.md, "The button").
- The eye isn't there for a saved password that the browser filled in. Many sites show it there
  too; Microsoft's Edge hides its own button then, for the same reason (spec: Only what was
  typed).
- Nothing hides the password after some time: it stays visible until the person hides it, sends
  it or leaves the page (spec: Showing the password).
- Without JavaScript there is no button, and everything works as today (spec: Showing the
  password).
- The Russian name of the button, which only screen readers say, is «Показать пароль».

## Capabilities

### New Capabilities

- `identity/passwords`: how people type a password on the sign-in pages, and what happens to it
  in the browser.

### Modified Capabilities

None. `app/sign-in` is about the app, `identity/language` about the words.

## Impact

- `apps/services/identity`: the password field of three pages with its script, styles and one
  word in two languages, how a page allows its scripts, tests, and the README.
- No change to the app, the gateway, a database or what the pages send, and no new package.
