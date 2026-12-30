# widgetbook

A playground with the components and pages of the app, each alone and in every state, built with
[Widgetbook](https://docs.widgetbook.io) (the free package only). What Storybook is for the
web, this is for Flutter.

```bash
cd apps/clients/widgetbook
flutter run -d chrome
```

Press `r` in the terminal to reload after a change. The theme, phone size and text size are
under _Addons_ on the right.

## Adding a component

Describe its states as use cases in `lib/`, next to the others, and add them to `useCases`
in [playground.dart](lib/playground.dart). A state that a spec describes gets the name of
its scenario.

[use_cases_test.dart](test/use_cases_test.dart) then checks each one: whether its touch
targets are large enough and have labels, and whether it fits a narrow phone and letters
twice as large. It can't see whether that also looks good, so try both under _Addons_.

_Examples_ are pages made of the components alone, with invented data, to see whether the
components work together. A page leaves when the app has it.

## Adding a page of the app

_Pages_ has the real pages of the [app](../app/README.md), so that they get the same pictures
and checks as components. A use case shows a page in one state: `pageOfApp` gives it invented
data in place of its repositories, a time of the day that stands still, and the bar if it's a
main page. It gets the name of the scenario it belongs to, too.

## Approved pictures

The [golden test](test/golden_test.dart) draws every use case in every theme and compares it
with its picture in `test/goldens`, so a component can't change its look unnoticed. After a
change on purpose:

1. `pnpm nx goldens-update widgetbook`
2. Look at the changed pictures: they are what the review approves.
3. Commit them with the change.

Any computer will do for this: the comparison ignores how macOS, Windows and Linux smooth
the edges of letters ([picture_comparator.dart](test/support/picture_comparator.dart)).

When the test fails, `test/failures` shows the approved picture, the new one and the
difference.
