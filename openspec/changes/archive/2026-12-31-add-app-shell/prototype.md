# Prototype

## Prototype

The pictures come from a clickable prototype: a throwaway copy of the playground with these
pages, and an Android build of it with the icon and the start screen. It runs on the
author's computer only, isn't published, and no part of it is copied into the app.

Everything is drawn with the components, colours and text styles the design system already
has, unless a section below says otherwise.

## ADDED

### Screen: Main pages and Add food

![The Diary in the dark theme, Goals in the light theme, and Add food](prototype/main-pages.png)

- **Scenarios:** Opening the app; Going to another main page; Opening and closing Add food;
  Back from Add food; Back from another main page.
- **Components:** `AppPage`, `PageHeader`, `AppNavigationBar`.
- Add food lies on top of the page it was opened from, without the bar.
- One sentence stands in for the content of each page until its own step builds it.

| Where    | English                                   | Russian                                     |
| -------- | ----------------------------------------- | ------------------------------------------- |
| Bar      | Diary, Goals, Settings                    | Дневник, Цели, Настройки                    |
| Diary    | Your meals and calories will be here.     | Здесь будут ваши приёмы пищи и калории.     |
| Goals    | Your goals will be here.                  | Здесь будут ваши цели.                      |
| Add food | Searching and scanning food will be here. | Здесь будут поиск и сканирование продуктов. |

### Screen: Settings

![Settings: dark, light, dark with a plain background, and in Russian at night](prototype/settings.png)

- **Scenarios:** Following the phone; Choosing a theme; Plain background; Choosing a
  language; Finding one's own language; The app in Russian; The next start; The next start
  in the chosen language.
- **Components:** `AppPage` (dimmed), `PageHeader`, `SectionTitle`, `Segments`,
  `AppNavigationBar`.
- Every choice applies the moment it's tapped, so there is no button to save.
- All options are visible at once, instead of a switch or a list to open.

| Part       | English                  | Russian                 |
| ---------- | ------------------------ | ----------------------- |
| Theme      | Auto, Dark, Light        | Авто, Тёмная, Светлая   |
| Background | Sky, Plain               | Небо, Однотонный        |
| Language   | Auto, English, Русский   | Авто, English, Русский  |
| Below      | Auto follows your phone. | «Авто»: как в телефоне. |

### Screen: The sky of the day

![Morning, midday, evening and night in the dark theme](prototype/skies-dark.png)

![Morning, midday, evening and night in the light theme](prototype/skies-light.png)

- **Scenarios:** A new part of the day begins; Coming back later.
- The four skies exist already. New is only that the time picks one: morning from 5:00,
  midday from 11:00, evening from 17:00, night from 22:00.

### Screen: The start screen

![The start screen on a dark and on a light phone](prototype/start-screen.png)

- **Scenarios:** Starting the app.
- Android draws it, before the app runs: the logo on the background colour of the theme.

### Component: The app's icon

![Four backgrounds for the icon, round and square, large and small, on a dark and a light home screen](prototype/icon.png)

- **Scenarios:** The icon among other apps; Icons in the colours of the wallpaper.
- The logo on the evening sky (**C**), picked in review from these four. The last row is what
  Android makes of it for people who want all icons in the colours of their wallpaper.
- The outer arc has a contrast of at least 3.3:1 on C, more than the 3:1 we ask of graphics.
- If C doesn't convince on a real home screen, B is the next to try: its sky is the furthest
  from the red of the arc. A looks like many other dark icons, and on D the inner arc almost
  disappears (1.5:1).

### Component: The tab icon

![Three tab icons at 16 and 32 pixels and enlarged, on light and dark tabs](prototype/tab-icon.png)

- **Scenarios:** A sign-in page in a browser.
- The logo alone (left), as large as a tab allows, in the colours of the browser's theme. On
  the background of the app's icon (middle, right) too little of it is left at 16 pixels.

## MODIFIED

### Component: AppPage

![A scrolled page before and after, in the dark and in the light theme](prototype/status-bar.png)

- **Scenarios:** Scrolling a long page.
- **Before** (first and third picture), the page passes right below the clock, and the two
  can't be told apart. **After**, the background colour of the theme fades in behind the
  clock as soon as the page is scrolled. A page that isn't scrolled looks as before.

## REMOVED

### Component: Flutter's icon

The icon that Flutter puts into a new project, on Android and on the web. Ours replaces it.

## States

- **Empty, loading, error:** none of these pages loads anything. A stored choice that can't
  be read isn't an error for people: they see the default.
- **Long content:** Settings on a phone 320 wide, and with letters twice as large.

![Settings in Russian on a narrow phone, and with letters twice as large](prototype/settings-small.png)

- **On a computer's browser** the pages are as wide as the window. That is for Step 9.

## Accessibility

- **Order:** the page from top to bottom, then the bar, then the button that adds food. On
  Add food, the button that closes it comes first.
- **Labels:** the button with the plus is called "Add food", the one with the cross "Close",
  both in the app's language. Each choice in Settings is announced with the name of its
  part and whether it's selected.
- **Contrast:** the soft text in Settings stays below the bright top of the sky, on a dimmed
  page, as the design system asks. Behind the clock lies at least 80% of the background
  colour.
- **Colour alone** never carries a meaning: the open page and the selected option are also
  bold.

## Open questions

None.
