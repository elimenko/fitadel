# Tasks

## 1. The pages

- [x] 1.1 Add the rule that picks the language (design.md, decision 1) and the words of the pages
      in both languages (decisions 3 and 5, prototype/words.md). Verify: unit tests for the app's,
      the link's and the browser's language and for none of them, with `ru-BY`, `pl ru`, an
      unknown, a repeated and an empty value; for 1, 2, 5 and 21 minutes in both languages.
      Mutation: the browser's languages count more than the app's.
- [x] 1.2 Let every page take its words and its language from there (decision 4), the engine's own
      pages too, while the controllers only say what happened. Verify: the English pages are the
      same as on `main`, compared as HTML in all 31 states; a test renders every page in Russian,
      finds `lang="ru"` and no Latin letters except in names. Mutations: one Russian text is
      English; one title is written in the component again.
- [x] 1.3 Read `ui_locales` from the sign-in, and on the engine's pages from the request. Verify:
      integration tests for each scenario of "English and Russian" and "The language of the app",
      each with a browser in the other language. Mutation: the engine's error page looks only at
      the browser.
- [x] 1.4 Describe the rule, where the words are and what a further language needs in identity's
      README, and the way from the app to the pages in `docs/architecture/authentication.md`.
      Verify: `node tools/docs/check-mermaid.mjs` passes, and the links work.

## 2. Emails and their links

- [x] 2.1 Write the five emails in both languages, and hand the language from the page to the
      email (decision 4). Verify: the English emails are the same as on `main`, apart from the
      link; unit tests that every Russian email has `lang="ru"` and no Latin letters except in
      names, and that a name full of HTML is escaped in both languages. Mutation: the email about
      the changed password is always English.
- [x] 2.2 Put the language into the links, and keep it in the form behind them and in the address
      after the script has run (decision 2). Verify: integration tests for each scenario of
      "Emails in the language of the page", and tests that the link's query holds only the
      language and that a link without one follows the browser. Mutations: the link without
      `lang`; the form without it.
- [x] 2.3 Add the language of links to identity's README, where it describes them. Verify: the
      example there is a link as the service writes it.

## 3. Long words

- [ ] 3.1 Add the rule that divides long words where few letters fit on a line (prototype.md,
      "Every page, with large letters"). Verify, measured in a browser in all 31 states and both
      languages: nothing is wider than the screen at 390, 360 and 320, zoomed to twice the size,
      and with the browser's letters twice as large. Without the rule, some Russian titles are.
      At normal size, pictures of the English pages are the same as on `main`, pixel by pixel.

## 4. Checks and review

- [ ] 4.1 Run `pnpm nx affected -t lint test build`, `pnpm nx run identity:integration`,
      `pnpm exec openspec validate translate-sign-in-pages --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all pass.
- [ ] 4.2 Go through the scenarios in a browser against the local stack, from the address that the
      app opens: a wrong password, a new account whose email from Mailpit opens in a browser in
      English, a new password, an app with an unknown name, a sign-in that has expired. Verify:
      each does what the spec says and looks like prototype.md.
- [ ] 4.3 Run `openspec-verify-change translate-sign-in-pages` and ask the change-reviewer subagent
      to review `translate-sign-in-pages`; fix or record every finding. Verify: no unresolved
      blocker or critical finding.

## Workflow follow-up

- When archiving, tick "English and Russian localization" in the roadmap.
- In the next round on a phone, look at the pages in Russian there too, once with large letters
  (design.md, Risks).
