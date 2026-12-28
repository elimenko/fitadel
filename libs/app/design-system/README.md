# app-design-system

Theme and components of the Fitadel app, as the Dart package `fitadel_design_system`.
Colours, text styles and distances are generated from
[shared-design-tokens](../../shared/design-tokens/README.md); see every one of them in the
[playground](../../../apps/clients/widgetbook/README.md).

```dart
MaterialApp(
  theme: buildAppTheme(.light, .sky), // .plain for people who prefer no sky
  darkTheme: buildAppTheme(.dark, .sky),
);

// Around the content of a page
AppBackground(daytime: .midday, child: …);

// In a component
Text('of 120 g', style: AppTextStyles.label.copyWith(color: context.colors.textSoft));
```

- **Colours come from the theme**, `context.colors`. The lint rule `no_raw_colors`
  ([app-lints](../lints/README.md)) reports any other.
- **Components take plain values and callbacks.** They know neither Riverpod nor the API
  ([ADR-0016](../../../docs/adr/0016-app-layers-with-riverpod.md)).

## Where colours can be read

A sky is bright at the top, so not every colour works everywhere on it. The
[contrast test](test/contrast_test.dart) measures each colour at the worst point of the
places it's allowed in:

| What                             | Where                                                                                          |
| -------------------------------- | ---------------------------------------------------------------------------------------------- |
| `text`                           | anywhere                                                                                       |
| `textSoft`                       | anywhere, except in the first 110 px of a page that isn't dimmed: the midday sun is there      |
| cards (`surface`)                | from 500 px down, or below the first 110 px of a dimmed page                                   |
| nutrients: `protein`, `carbs`, … | on a `groove` or on a card, never directly on a sky                                            |
| `carbs`                          | always with the amount beside it: in the light theme, no yellow is both clear and unlike fibre |
| `outline`, `track`               | decoration only: too faint to carry meaning                                                    |

So the sky scrolls with the content (`AppBackground` goes inside the scroll view), and a
page with cards near its top is `dimmed`.

Run `pnpm nx test app-design-system` for the tests.
