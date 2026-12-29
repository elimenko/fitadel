# design-tokens

The look of Fitadel as data: colours, skies, text styles, distances and rounded corners
([ADR-0017](../../../docs/adr/0017-design-tokens-from-one-source.md)). The source is JSON in the
[Design Tokens format](https://www.designtokens.org/). Two files are generated from it and
committed:

- [tokens.dart](../../clients/design-system/lib/src/generated/tokens.dart) in the design
  system, for the app;
- [design-tokens.ts](../../../apps/services/identity/src/generated/design-tokens.ts) in
  identity, for the sign-in pages: CSS variables such as `--color-text-soft` for the role
  `textSoft`. They have the dark and the light theme and the sky at midday.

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
