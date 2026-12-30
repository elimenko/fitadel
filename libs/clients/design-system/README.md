# design-system

Theme and components of the Fitadel app, as the Dart package `fitadel_design_system`.
Colours, text styles and distances are generated from
[design-tokens](../../shared/design-tokens/README.md); see every one of them in the
[playground](../../../apps/clients/widgetbook/README.md).

```dart
MaterialApp(
  theme: buildAppTheme(.light, .sky), // .plain for people who prefer no sky
  darkTheme: buildAppTheme(.dark, .sky),
);

// A page
AppPage(daytime: .midday, header: const PageHeader('Goals'), children: […]);

// In a component
Text('of 120 g', style: AppTextStyles.label.copyWith(color: context.colors.textSoft));
```

## Which component when

Take Material's widget wherever it has one that fits: the theme already gives it our look,
so don't style it. Our own components are only for what Material doesn't have.

| For                                     | Take                                                                                                 |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| a page                                  | `AppPage` with a `PageHeader`                                                                        |
| what stays at the bottom of a page      | `AppNavigationBar` on a main page, else `BottomBar`                                                  |
| the button of a page with little on it  | the `footer` of `AppPage`, at the lower end where a thumb reaches it                                 |
| the one main action of a page           | `MainButton`                                                                                         |
| the main action of a small area         | Material's `FilledButton`                                                                            |
| any other action                        | Material's `FilledButton.tonal`, or `TextButton` when people rarely need it                          |
| one of several suggestions              | Material's `OutlinedButton`                                                                          |
| an action with an icon only             | Material's `IconButton`, always with a `tooltip`                                                     |
| an icon                                 | `AppIcon`                                                                                            |
| the logo                                | `AppLogo`, next to the name                                                                          |
| a message that something went wrong     | Material's `Card` with a `ListTile`: `AppIcons.problem` in the colour `error`, the text in `body`    |
| things that belong together             | Material's `Card`, with `ListTile`s and a `Divider` between them                                     |
| the name of a part of a page            | `SectionTitle`                                                                                       |
| a choice of one from two to four        | `Segments`                                                                                           |
| a number to type                        | `NumberRow` in a card, `AmountStepper` for the amount of a food, else `NumberField`                  |
| a row in that card with nothing to type | `ResultRow`                                                                                          |
| text to type                            | Material's `TextField`                                                                               |
| eaten and burned calories of a day      | `EnergyArcs` with `ArcsNumber`, `ArcsPrompt` or `ArcsField` in the middle, and `EnergyFigures` below |
| nutrients of a day                      | `NutrientBars`                                                                                       |
| nutrients in a food                     | `NutrientAmounts`, on a card                                                                         |
| where the calories of a meal come from  | `EnergySplitBar`                                                                                     |
| the days of a week                      | `WeekStrip`                                                                                          |
| a meal                                  | `MealCard`, with a `ListTile` for each food                                                          |
| a food that one tap adds                | `QuickAddTile`                                                                                       |

- **Colours come from the theme**, `context.colors`. The lint rule `no_raw_colors`
  ([lints](../lints/README.md)) reports any other.
- **Components take plain values, callbacks and words.** They know neither Riverpod nor the
  API ([ADR-0016](../../../docs/adr/0016-app-layers-with-riverpod.md)), and don't translate.
- **What reacts to a finger is at least 48 wide and high and has words for screen readers**,
  even where it looks smaller.
- **Everything has room to grow**: for longer words in another language, letters twice as
  large, a phone 320 wide. The playground checks this for every use case.
- **The sign-in pages are HTML with the same tokens** and their own version of the page,
  the main button and the text field
  ([styles.ts](../../../apps/services/identity/src/interaction/styles.ts)): a change to the
  shape of one of these belongs there too.

## Where colours can be read

A sky is bright at the top, so not every colour works everywhere on it. The
[contrast test](test/contrast_test.dart) measures each colour at the worst point of the
places it's allowed in:

| What                             | Where                                                                                                       |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `text`                           | anywhere                                                                                                    |
| `textSoft`                       | anywhere, except in the first 110 px of a page that isn't dimmed: the midday sun is there                   |
| cards (`surface`)                | from 500 px down, or below the first 110 px of a dimmed page                                                |
| nutrients: `protein`, `carbs`, … | on a `groove` or on a card, never directly on a sky                                                         |
| `carbs`                          | with its amount in words, or only to decorate: in the light theme, no yellow is both clear and unlike fibre |
| `outline`, `track`               | decoration only: too faint to carry meaning                                                                 |
| `error`                          | an icon or a border, never words: the message next to it is in `text`                                       |
| the logo                         | from 160 to 320 px down, on a dimmed page                                                                   |

So the sky scrolls with the content, which `AppPage` takes care of, and a page with cards
near its top is `dimmed`. While a page is scrolled, `AppPage` also lays the `background` colour
behind the phone's clock, which would get lost in what passes below it.

Run `pnpm nx test design-system` for the tests.
