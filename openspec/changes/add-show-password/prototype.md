# Prototype

## Prototype

The pictures show the real pages of `identity`, recorded from the service, with the button put in
by a throwaway script on the author's computer. The button worked: the passwords in the pictures
were typed and shown in Chrome.

Only the password field changes. Nothing on the pages moves.

## ADDED

### Component: The button

![Three ways to offer it, in English, in Russian and with large letters: an eye in the field, a word in the field, a checkbox below it](prototype/options.png)

**A, the eye, was chosen.** The lowest row decides: Russian, with letters twice as large.

- **A, an eye in the field:** most people know it from their phone. It needs no space of its own,
  and leaves the field its width, however large the letters are. What the button does is said by a
  picture, not by a word.
- **B, a word in the field:** says what it does. But it grows with the letters, until only half of
  the password has room next to it.
- **C, a checkbox below it:** the clearest one, and the field keeps its full width. But every page
  gets one more line, and the button to sign in moves down, on a phone closer to the keyboard.

Its states:

- **Hidden:** an eye, in the softer colour of texts. Press it to see the password.
- **Shown:** the eye is crossed out. Press it to hide the password.
- **Not there:** when the browser has filled in a saved password, and without JavaScript.

The pages have no button with just an icon yet, so no existing one will do. The eye is drawn like
the app's icons: thin lines with round ends, in a box of 24 by 24.

## MODIFIED

### Screen: Signing in

![The sign-in page with a hidden password, with a shown one in English and in Russian, and with a shown one on a light background](prototype/signing-in.png)

- **Scenarios:** Looking for a typing mistake (first and second picture); Hiding it again (the
  other way round); A page that comes back (as the first one, with its message and an empty
  field); Sending it, and Leaving the page (hidden, as the first one).

### Screen: Signing in, with a saved password

![A saved login that Chrome has filled in, without the button, and the same field after emptying it and typing](prototype/filled-in.png)

- **Scenarios:** A saved password (first picture; the lighter fields are Chrome's sign that it
  has filled them in); Typing it after all (second picture). A browser without JavaScript looks
  like the first one, with empty fields.

### Screen: Creating an account, and a new password

![Creating an account and choosing a new password with a shown password, in Russian after a password that was too short, and with a hidden password on a light background](prototype/new-password.png)

- **Scenarios:** Choosing a password.

### Screen: Every page with a password, with large letters

![Signing in with a hidden and a shown password, and a new password in Russian, with letters twice as large](prototype/large-letters.png)

- A phone 360 wide, where only the letters are twice as large. A password that is longer than the
  field moves along while typing, as before.

Three scenarios can't be seen in a picture: With a screen reader (below), A browser that reopens
its pages, and A keyboard that means well.

## States

- **Empty:** the eye is there before anything is typed, so people can also press it first and then
  type.
- **Loading:** not applicable. The pages arrive complete.
- **Error:** the message and the field are where they were.
- **Long content:** measured on all pages in both languages: 390, 360 and 320 wide, zoomed to twice
  their size, and with only the letters twice as large. Nothing is wider than the screen.

## Accessibility

- **Order:** from the email to the password, then to the eye, then to "Sign in". Enter in the
  password field signs in, as before. Space or Enter on the eye shows and hides.
- **Label:** "Show password" or «Показать пароль», and whether it is on. The name stays the same
  in both states, because screen readers say the state themselves.
- **Focus:** pressing the eye with a finger or a mouse leaves the cursor in the field, so a phone's
  keyboard stays open. The eye has the same outline as every button when it's reached by keyboard.
- **Size:** 48 by 48, as large as the field is high.
- **Contrast:** 12.5 to 1 on dark and 7.8 to 1 on light, where 3 to 1 is required.

## Open questions

None.
