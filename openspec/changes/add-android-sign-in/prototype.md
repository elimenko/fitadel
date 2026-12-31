# Prototype

## Prototype

The pictures come from the same clickable prototype as those of `add-app-shell`: a throwaway
copy of the playground, on the author's computer only. In it, "Sign in" leads straight to the
Diary. The pages in the browser aren't part of it: they stay as they are.

## ADDED

### Screen: Welcome

![The welcome page at midday, in the light theme in the morning, in Russian in the evening, and while signing in](prototype/welcome.png)

![The welcome page after being signed out, without a connection, after a failed sign-in, and on the web](prototype/welcome-messages.png)

- **Scenarios:** first row: The first start; Cancelling; While they sign in. Second row: After
  a long break and A new password (first picture); No connection; An answer to a sign-in
  nobody started; The web version.
- **Components:** `AppPage` (dimmed), `AppLogo` (new), `MainButton`, Material's `Card` and
  `ListTile` for a message.
- One button for everyone: whether people have an account or not is a question for the page
  that follows, where they can do both.
- The language and the theme are those of the phone, because Settings can't be reached yet.

| Where             | English                                                                | Russian                                                                    |
| ----------------- | ---------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| Below the name    | What you eat and what you burn, day by day.                            | Сколько съедено и сожжено, день за днём.                                   |
| Button            | Sign in                                                                | Войти                                                                      |
| Button, meanwhile | Signing in…                                                            | Входим…                                                                    |
| Below the button  | New here? You can create an account on the next page.                  | Нет аккаунта? Создайте его на следующем шаге.                              |
| Signed out        | You’ve been signed out. Sign in again to continue.                     | Сеанс завершён. Войдите снова, чтобы продолжить.                           |
| No connection     | Can’t reach Fitadel. Check your connection and try again.              | Нет связи с Fitadel. Проверьте интернет и попробуйте ещё раз.              |
| Anything else     | The sign-in didn’t work. Try again.                                    | Не получилось войти. Попробуйте ещё раз.                                   |
| Web version       | Signing in from the browser comes later. For now, use the Android app. | Вход из браузера появится позже. Пока пользуйтесь приложением для Android. |

### Screen: The question before signing out

![The question in English on a dark and in Russian on a light page](prototype/signing-out.png)

- **Scenarios:** Signing out in Settings; Changing their mind; Signing out without a
  connection.
- **Components:** Material's `AlertDialog` with a `TextButton` and a `FilledButton`.
- It answers what people worry about here: whether their diary is gone.

| Where   | English                                                    | Russian                                                               |
| ------- | ---------------------------------------------------------- | --------------------------------------------------------------------- |
| Title   | Sign out of Fitadel?                                       | Выйти из Fitadel?                                                     |
| Text    | Your diary stays in your account. Sign in again to see it. | Дневник останется в вашем аккаунте. Чтобы увидеть его снова, войдите. |
| Buttons | Cancel, Sign out                                           | Отмена, Выйти                                                         |

### Component: AppLogo

The logo, drawn from the same file as the app's icon. Its only choice is its width; the
colours come from the theme. `AppIcon` can't do this: it draws thin lines in one colour.

### Component: The icon of a message

A circle with an exclamation mark, the one the sign-in pages already use for a problem. The
app's set of icons doesn't have it yet.

## MODIFIED

### Screen: Settings

![Settings before, after, and after with letters twice as large and a long address](prototype/settings.png)

- **Scenarios:** Looking at the account.
- **Before** (first picture), Settings begin with the theme. **After**, the account comes
  first, with its email address and the button to sign out.
- When the address and the button don't fit side by side, because the letters are large or the
  address is long, the button goes below. An address wider than the card continues on the next
  line. Nothing is cut off, because this is where people check which account it is.
- The words: Account, Sign out; in Russian Аккаунт, Выйти.

### Component: AppPage

It gets room at the lower end for a page with little on it: the button of the welcome page
sits where a thumb reaches it, on the sky instead of on a bar. When a page doesn't fit the
screen, this part comes after the rest and scrolls along. Before, everything on a page
started at its top.

## States

- **Empty:** the welcome page is the empty state of the app.
- **Loading:** while the browser is open, and until the app has its answer, the button says
  "Signing in…". Opening the app shows no loading: whether someone is signed in is known from
  the phone's storage before the first page.
- **Error:** the three messages above. They stay until the button is pressed again.
- **Long content:** a long address and letters twice as large, in the picture of Settings. The
  welcome page scrolls when it doesn't fit.

## Accessibility

- **Order:** on the welcome page the logo's name, the sentence, a message if there is one, the
  button, the text below it. In Settings the account comes first.
- **Announcements:** a message on the welcome page is read out when it appears, because it
  comes without anything being touched.
- **Labels:** the logo is decoration, the name "Fitadel" follows it. The question before
  signing out is announced with its title, and going back means "Cancel".
- **Contrast:** the message is in the normal text colour; only its icon has the colour of
  errors, as the design system asks. The outer arc of the logo has at least 3.2:1 on every
  sky, because the page is dimmed like Settings; otherwise it would be 2.4:1 in the morning.

## Open questions

None. The words are a proposal and easy to change.
