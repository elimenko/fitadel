# app-lints

Lint rules of our own for the Dart code, as an
[analyzer plugin](https://dart.dev/tools/analyzer-plugins). The root
[analysis_options.yaml](../../../analysis_options.yaml) switches them on for every package,
so they show up in the editor and in `pnpm nx lint <project>`.

| Rule            | Reports                                                                            | Instead                                                                                                       |
| --------------- | ---------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| `no_raw_colors` | `Color(0xFF…)`, `Colors.red` and the like in `lib/` (`Colors.transparent` is fine) | `context.colors`, or a new design token ([ADR-0017](../../../docs/adr/0017-design-tokens-from-one-source.md)) |

For a justified exception, say why and ignore the line:

```dart
// The camera's picture needs pure black around it in every theme
// ignore: fitadel_lints/no_raw_colors
const Color(0xFF000000)
```

A new rule goes into `lib/src`, is registered in `lib/main.dart` and gets a test. Run
`pnpm nx test app-lints` for the tests.
