# Tasks

## 1. The scripts of a page

- [x] 1.1 Let a page allow exactly the scripts that its components put on it, and take the hash out
      of the three calls that hand it over today (design.md, decision 1). Nothing that people see
      changes. Verify: a unit test renders every page and compares its scripts with its policy, and
      a page without a script has no `script-src`; the tests of the pages behind emailed links pass
      unchanged. Mutation: a script is put on the page without being noted down.

## 2. The button

- [x] 2.1 Make the password field one component with its button and script, used by the three pages,
      with the button's name in both languages and the look of prototype.md (decisions 5, 6 and 8).
      Verify: unit tests for "Choosing a password", "With a screen reader" and "A browser without
      JavaScript": each of the pages has the button, hidden until the script runs, named in the
      language of the page; for "A keyboard that means well": the field switches capital letters,
      corrections and spelling off. An integration test for "A page that comes back": after a wrong
      password the field is empty and hidden. Mutation: the browser may check the spelling.
- [x] 2.2 Write the script (decisions 2, 3, 4 and 7). Verify: unit tests run it against a stand-in
      for the page: "Looking for a typing mistake", "Hiding it again", "A saved password", "Typing
      it after all", "Sending it", "Leaving the page", "A browser that reopens its pages".
      Mutations: pressing always shows; one letter typed after a saved password brings the button
      back; Firefox's way of filling in counts as typing; `autocomplete` stays as it is while the
      password is shown; sending doesn't hide; leaving doesn't hide.
- [x] 2.3 Say in identity's README what the button does and how a page allows its scripts, and
      correct what calls the script for emailed links the only one. Verify: no sentence and no
      comment says any more that the sign-in page has no script.

## 3. Checks and review

- [x] 3.1 Run `pnpm nx affected -t lint test build`, `pnpm nx run identity:integration`,
      `pnpm exec openspec validate add-show-password --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all pass.
- [x] 3.2 Go through the scenarios in Chrome against the local stack, in both languages, also with a
      saved login. Look for a shown password on the disk, with an ordinary field as the control, at
      the field in Edge, and at the cursor in Safari's engine. Verify: each does what the spec says
      and looks like prototype.md; the pages without a password are the same as on `main`, pixel by
      pixel; nothing is wider than the screen (prototype.md, States).
- [x] 3.3 Run `openspec-verify-change add-show-password` and ask the change-reviewer subagent to
      review `add-show-password`; fix or record every finding. Verify: no unresolved blocker or
      critical finding.

## Workflow follow-up

- In the next round on a phone: pressing the eye leaves the keyboard open, the keyboard suggests
  nothing while the password is shown, a saved login has no eye, and whether a shown password can
  be read in the lists of open apps and tabs (design.md, Risks).
