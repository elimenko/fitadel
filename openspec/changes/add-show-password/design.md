# Design

## Context

Three pages of `identity` ask for a password: signing in (also to connect Google), creating an
account, and choosing a new password. The server renders them, and their Content Security Policy
lets the browser run no script, with one exception: the script behind emailed links, allowed by
its hash on its two pages.

Without a script a page can't switch a field between dots and text. Only Microsoft's Edge brings
a button of its own for it.

What this design relies on was tried with the recorded pages of the service and a prototype of the
script, in Chrome 159, in Edge 159 and in the engine of Safari, on a Mac, and again with the
finished pages. The results stand with the decisions.

## Diagrams

No component, connection or table changes, and no request: the pages send what they send today.
The screens are in [prototype.md](prototype.md). New is what can happen to the field:

```mermaid
stateDiagram-v2
    state "Hidden, with the button" as Hidden
    state "Shown" as Shown
    state "Hidden, without the button" as Filled

    [*] --> Hidden: the page opens
    Hidden --> Shown: press the button
    Shown --> Hidden: press it again, send the form or leave the page
    Hidden --> Filled: the browser fills in a saved password, or an undo leaves text in the field
    Shown --> Filled: the browser fills in a saved password, or an undo leaves text in the field
    Filled --> Hidden: the field is emptied
```

## Goals / Non-Goals

**Goals:**

- The pages stay as closed as they are: they run our own scripts and no others.
- A password that was shown is in no more places than one that wasn't.
- The pages work without JavaScript, as today.

**Non-Goals:**

- Protecting a password from somebody who can use the browser's developer tools. They could
  always read it.

## Decisions

### 1. A page allows exactly the scripts that its components put on it

The field, the button and the script are one component, and the script is a constant. While a page
is rendered, every script of ours is noted down, and the page's policy is made of the hashes of
what was noted. So a page that gets a password field gets the permission with it, and a page
without a script goes on allowing none. The three calls that hand a hash over today no longer do.

What is noted down is allowed, so it must never hold anything that somebody has typed. The
compiler sees to that: a page takes only our two constants as scripts, and no text that is put
together from something else.

- _Handing the hash over wherever such a page is rendered_, as today: that would be fourteen
  places. If one is forgotten, the button silently isn't there, because browsers report it only
  in their console.
- _Reading the scripts out of the finished page_ would allow an injected one as well.
- _Allowing both scripts on every page_ would do no harm, but error pages need none.
- _A script file with `script-src 'self'`_ would allow every script file that the service ever
  serves, and needs one more request.

### 2. Only what was typed can be shown

If the button also showed a saved password, anyone with an unlocked phone could open the sign-in
page, let the browser fill it in, and read it with one press. That was easy with the first
prototype. Chrome itself may ask for the fingerprint before it shows a saved password.

So the button disappears as soon as the field changes in any other way than by typing, pasting,
dropping or deleting text, and comes back when the field is empty. Edge has
[the same rule](https://learn.microsoft.com/en-us/microsoft-edge/web-platform/password-reveal) for
its own button: otherwise one changed letter would be enough to read the rest.

The page can tell: when a person types or pastes, the browser says so (`inputType`). When Chrome
filled in a saved password, it said nothing. Safari on an iPhone
[doesn't either](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/editing/cocoa/AutofillElements.cpp),
and Firefox
[says](https://github.com/mozilla-firefox/firefox/blob/main/dom/html/TextControlState.cpp) that it
replaces the text (both from their sources).

"Undo" is one of the other ways. In Chrome it brings a saved password back into a field that was
emptied, and with the prototype's script one press then showed it.

The price of the rule: in rare cases the button goes away although the person has typed
everything, until they empty the field. That happens after an "undo", and when Safari on a Mac puts
an accent on a letter that is already there (tried in its engine). Signing in works all the same.

Tried with a saved login in Chrome: with the rule, no added or removed letter and no "undo" makes
it readable.

- _Hiding the button with CSS while the browser marks the field as filled in_ isn't enough: the
  mark goes away with the first changed letter. It's only used for what the script isn't told:
  Chrome draws a saved password into the field when the page opens, and also when it only offers
  one. As long as the field has the mark, there is no button, and the text is drawn as dots even
  if the field was shown before.
- _Showing it there too_, as many sites do, is simpler by a few lines.

### 3. Shown means an ordinary text field, and then the browser must not remember it

Chrome never saves [what a password field holds](https://chromium.googlesource.com/chromium/src/+/main/third_party/blink/renderer/core/html/forms/password_input_type.cc),
but it does save ordinary fields, to reopen its tabs after a restart. Tried with a page that says
`no-store`:

| The password is…                         | On the disk                            |
| ---------------------------------------- | -------------------------------------- |
| hidden                                   | no                                     |
| shown                                    | yes, in plain text, after some seconds |
| shown, with `autocomplete="off"` as well | no                                     |

So the field gets `autocomplete="off"` while the password is shown. When it is hidden again, the
field is what it was. Chrome's password manager then decides the same as for a password that was
never shown: it offers to save it (from its own log).

### 4. Hidden again when the form is sent and when the page goes away

Otherwise browsers and password managers may take the password for ordinary text. The
[British government's design system](https://design-system.service.gov.uk/components/password-input/)
does the same. When the browser refuses to send the form, because the email is missing for
example, the password stays visible.

### 5. Nothing corrects what people type, or suggests how to go on

The field switches capital letters, corrections, spelling and suggestions off, always and not only
while the password is shown. Some spelling checks
[send the text to a server](https://www.itpro.com/security/vulnerability/370010/what-is-spell-jacking).
Edge [predicts text](https://blogs.windows.com/msedgedev/2024/04/23/improving-text-editing-on-the-web/):
by the [HTML standard](https://html.spec.whatwg.org/multipage/interaction.html#writing-suggestions)
never in a password field, but in ordinary ones, and a shown password is in one of those.
On Android, Chrome tells the keyboard by itself that such a field
[holds a visible password](https://chromium.googlesource.com/chromium/src/+/main/content/public/android/java/src/org/chromium/content/browser/input/ImeUtils.java),
so the keyboard knows not to learn it.

### 6. The button keeps its name, and says whether it is on

It is called "Show password" in both states and carries `aria-pressed`, which screen readers say
by themselves. With it, the name
[shouldn't change](https://developer.mozilla.org/en-US/docs/Web/Accessibility/ARIA/Reference/Attributes/aria-pressed).

- _"Show" and "Hide" without `aria-pressed`_ needs one more hidden text that is read out after
  each press, in two languages.

### 7. The cursor stays in the field

Pressing the button with a finger or a mouse doesn't take the cursor out of the field, so a
phone's keyboard stays open and people type on where they were. The HTML standard keeps the cursor
when a field changes between these two kinds; tried in Chrome and in Safari's engine. With the Tab
key people reach the button as any other.

### 8. Two small things

- The button is hidden in the page, and the script makes it visible. Without JavaScript nobody
  sees a button that does nothing.
- Edge's own button is switched off. Otherwise there would be two eyes next to each other (tried).

## Security

- **Access control:** not applicable: no route, and nobody's data is read or changed.
- **Authentication and tokens:** no new token, client or step. What is checked on the server stays
  as it is. People nearby can read a shown password, so it's hidden until the person asks, on
  every page again.
- **Input validation:** not applicable: the forms send the same fields.
- **Injection:** the script is a constant without any value in it, the compiler accepts no other
  text as a script, and React escapes the name of the button. The policy still refuses every other
  script (decision 1); a test goes through all pages and compares their scripts with their
  policies. Our script only changes the field and the button. It sends nothing, and the policy
  allows it no connection.
- **API behavior:** not applicable: pages, no API.
- **Errors and logging:** nothing new is logged. The password goes to the server as before, in the
  body of the form.
- **Data protection:** the server stores nothing new. In the browser: decisions 2 to 5.
- **Configuration and secrets:** nothing new, and no new package.
- **Communication between services:** not applicable.
- **Cryptography:** the policy's hashes come from Node, as today.

## Risks / Trade-offs

- [Somebody reads a shown password over a shoulder or in a recording of the screen] → The person
  decides, every time again, and the button says what it does.
- [A person types a password and walks away, and somebody else presses the button] → Edge removes
  its button when the cursor leaves the field. Ours stays, because with a keyboard or a screen
  reader people have to leave the field to reach it.
- [Someone wants to see the saved password that the browser filled in] → They find it in the
  browser's settings, which can ask for the fingerprint, or empty the field and type.
- [A phone takes pictures of its open apps and tabs, for the lists in which people switch between
  them] → A shown password may be in one, as anything else on the screen, and Chrome for Android
  [writes them to the disk](https://chromium.googlesource.com/chromium/src/+/main/chrome/browser/thumbnail/cc/thumbnail_cache.cc).
  A page isn't asked before, and can't forbid it, so the spec names it as the exception. People
  can hide the password again first. To be looked at in the next round on the phone.
- [Something fills in a password and makes it look like typing, or changes the field without any
  sign] → Then the button is there, as on many sites. Chrome doesn't do that, tried. From their
  sources, neither do Firefox, Safari on an iPhone, and the password managers Bitwarden and
  KeePassXC. Not tried: Safari itself, and other password managers.
- [Chrome suggests a strong password and shows it itself] → Our button isn't there then, like for
  every password that was filled in. Nothing is lost.
- [Not tried on a phone] → On the list for the next round there: the keyboard stays open, and
  suggests nothing while the password is shown.
- [No test in CI opens a browser] → The script is tested in CI against a stand-in for the page, as
  the other one is. The checks in real browsers are done by a script for this change (tasks.md).
- Cost, failures, scaling: 2.6 kB more for each of these pages, 0.9 kB for the others, which have
  the same styles, and no further request. If the script fails, the page is what it is today.
