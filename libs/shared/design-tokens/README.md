# design-tokens

The look of Fitadel as data: colours, skies, text styles, distances, rounded corners, and the
logo ([ADR-0017](../../../docs/adr/0017-design-tokens-from-one-source.md)). The source is JSON in
the [Design Tokens format](https://www.designtokens.org/), and an SVG file for the logo. These
files are generated from it and committed:

- [tokens.dart](../../clients/design-system/lib/src/generated/tokens.dart) in the design
  system, for the app;
- [logo.dart](../../clients/design-system/lib/src/generated/logo.dart) there too: the logo on the
  app's pages;
- [design-tokens.ts](../../../apps/services/identity/src/generated/design-tokens.ts) in
  identity, for the sign-in pages: CSS variables such as `--color-text-soft` for the role
  `textSoft`. They have the dark and the light theme and the sky at midday;
- [logo.ts](../../../apps/services/identity/src/generated/logo.ts) in identity: the logo on the
  sign-in pages;
- [Android resources](../../../apps/clients/app/android/app/src/generated/res) in the app: its
  icon, and the logo and colours of the start screen;
- `icon.svg` in the [web version](../../../apps/clients/app/web/icon.svg) and in
  [identity](../../../apps/services/identity/src/assets/icon.svg): the icon in a browser's tab.

| File in `tokens/`                 | Holds                                                                   |
| --------------------------------- | ----------------------------------------------------------------------- |
| `palette`                         | base colours, by hue and step; the `-alpha` ones by opacity in percent  |
| `theme/dark`, `theme/light`       | what each colour is for: roles that refer to base colours               |
| `theme/dark-plain`, `light-plain` | the roles that change when the user prefers a plain background to a sky |
| `sky`                             | the four skies of a day, for the dark and the light theme               |
| `text`, `layout`                  | text styles by role; distances and rounded corners                      |

Components use roles, never base colours: a role has a value in every theme, and its
contrast is tested.

## Changing the look

1. Change the JSON. A new role goes into `theme/dark` (with its description) and
   `theme/light`; a new colour goes into `palette` first.
2. Run `pnpm nx tokens-generate design-tokens`. CI checks that the generated files are
   up to date.
3. Run `pnpm nx test design-tokens` (the JSON is consistent) and
   `pnpm nx test design-system` (people can read it). For a new role, add where it's
   used to the [contrast test](../../clients/design-system/test/contrast_test.dart).
4. Look at the result in the [playground](../../../apps/clients/widgetbook/README.md) and
   update its pictures. The sign-in pages have no pictures: open them in a browser.

## Changing the logo

[logo.svg](logo/logo.svg) is its only drawing. It consists of `<path>` lines with round ends and
one width, each in the colour of a role: `stroke="var(--color-burned)"`. A browser or a drawing
program that opens the file knows no roles and shows no colours. Keep the lines inside the
`viewBox`: a browser cuts off what is outside, Android doesn't.

1. Change the file and run `pnpm nx tokens-generate design-tokens`. It stops when the logo has
   something it can't draw everywhere, such as a filled shape or a see-through colour. Teach
   [logo.ts](src/logo.ts) and [generate.ts](src/generate.ts) to draw it then.
2. Run `pnpm nx test design-tokens`. It says when a line can hardly be seen on the background
   of Android's icon, or when some phones would cut it off.
3. Update the pictures of the [playground](../../../apps/clients/widgetbook/README.md) and look at
   them. Look at the sign-in pages and their tab in a browser, and at the app's icon and start
   screen on a phone, in both themes.

The background of Android's icon is one of the skies: `ICON_SKY` in [icon.ts](src/icon.ts) says
which one.
