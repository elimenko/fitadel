# Prototype

## Prototype

The pictures show the real pages of `identity`, with every text replaced from one list by a
throwaway script on the author's computer. The same list became the tables in
[prototype/words.md](prototype/words.md): all 91 texts, English and Russian side by side. The
script also searched the result for English words that were left over.

Nothing about the look changes, apart from long words with large letters (below). The pictures
are dark, as on a phone with a dark theme; the third one shows that light works the same way.

## MODIFIED

### Screen: Signing in

![The sign-in page in English as before, in Russian on a dark and on a light background, and with the request to wait 5 minutes](prototype/signing-in.png)

- **Scenarios:** A browser in another language (first picture, as before); Signing in in Russian;
  Another language than the phone's; An app that doesn't say its language; How long to wait
  (last picture).
- The same English words need different Russian ones: "Sign in" is «Вход» as a title, «Войти» on
  a button and «Войдите» within a sentence.
- Google's button says «Вход с аккаунтом Google». That's what Google's own button says in
  Russian where the English one says "Continue with Google", and its
  [guidelines](https://developers.google.com/identity/branding-guidelines) encourage translating
  it. The button's font has the Russian letters already.

### Screen: Back from Google

![Connecting Google to an account that exists already, and the page after a sign-in with Google that failed](prototype/google.png)

- **Scenarios:** A mistake on the page (second picture; a wrong password looks the same).

### Screen: Creating an account

![A password that was refused, the request to look into the inbox, the page behind the link, and the confirmed address](prototype/creating-an-account.png)

- **Scenarios:** Creating an account. The first two pages are in the app's browser, the last two
  open from the email, on any device.

### Screen: A new password

![Asking for a link, choosing the new password, the confirmation, and the page after a right password that was in a data breach](prototype/new-password.png)

- **Scenarios:** A forgotten password (there in English).

### Screen: Errors, and signing out in the browser

![A link that doesn't work anymore, a sign-in that took too long, an app that Fitadel doesn't know, and the question before signing out](prototype/errors.png)

- **Scenarios:** The time to sign in is over (second picture); An app that Fitadel doesn't know
  (third picture, with the technical line in English).

### Screen: Emails

![The five emails in Russian: a new account, an address that has one already, a forgotten password, no account for the address, a changed password](prototype/emails.png)

- **Scenarios:** Creating an account; An address that has an account already; A forgotten
  password.
- The large line is the subject. The look stays as plain as it is.

### Screen: Every page, with large letters

![A title that runs past the edge, and three pages whose long words are divided](prototype/large-letters.png)

- **Scenarios:** Large letters.
- A phone 360 wide, with the page at twice its size. **Before** (first picture), with the Russian
  words only: a long word makes the page wider than the screen. **After**, long words are
  divided, in Russian by the rules of Russian.
- Words are only divided where fewer than about 30 letters fit on a line. On every phone with
  letters of normal size, all pages look exactly as before.
- The browser inside other Android apps, where a link from an email can open, enlarges only the
  letters and not the page. There, a word that is wider than the screen breaks at the edge, without
  a hyphen.

## States

- **Empty, loading:** not applicable. The pages arrive complete.
- **Error:** the messages in the pictures and in the tables; they are where they were.
- **Long content:** the pages were measured in all of their 31 states and in both languages: 390,
  360 and 320 wide, zoomed to twice their size, and with letters twice as large, both as a setting
  of the browser and with an unchanged page around them. Nothing is wider than the screen.

## Accessibility

- **Screen readers** choose the voice by the language that a page declares, so each page and
  each email declares its own. Without that, an English voice would read the Russian text.
- **Order, focus, contrast:** unchanged.
- Messages that the browser itself shows, such as the one about an empty field, are in the
  browser's language.

## Open questions

None. The Russian texts are a proposal, and each is easy to change.
