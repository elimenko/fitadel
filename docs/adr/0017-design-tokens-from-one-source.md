# ADR-0017: Generate design tokens for the app and the sign-in pages from one source

- **Status:** Accepted
- **Date:** 2026-12-28

## Context

The same design is needed in two technologies: the Flutter app (Dart) and the sign-in
pages that `identity` serves (HTML and CSS). Both need the same colours, type sizes,
spacing and corner radii, in a dark and a light theme.

Written by hand in both places, these values drift apart: every change has to be made
twice, and nothing notices when one is forgotten. Components will be built on the names of
these values, called design tokens, so renaming them later touches every component.

## Considered options

1. **JSON in the Design Tokens format, built with Style Dictionary.**
   - Pros: an open format with a stable version (2025.10) that design tools are adopting;
     Style Dictionary is the common tool for it and writes CSS variables out of the box;
     tokens can refer to each other.
   - Cons: its Dart output is one flat list of constants, so themes need our own template;
     one more development dependency.
2. **Dart as the source,** with a script that writes the CSS.
   - Pros: the app, the main user of the tokens, needs no extra step.
   - Cons: the sign-in pages would depend on Dart code; no design tool reads it; the script
     is ours to maintain.
3. **By hand in both places,** with a test that compares them.
   - Pros: nothing to generate.
   - Cons: every change is still made twice, and the test has to read both Dart and CSS.

## Decision

We will keep the tokens as **JSON in the Design Tokens format and generate Dart and CSS
from it with Style Dictionary**, because both sides then always get the same values, and
the source isn't tied to either of them.

- **Two levels.** Base values (a particular red) and roles that refer to them (burned
  calories, protein, secondary text). Components only use roles. A theme maps the same
  roles to other values.
- **Generated files are committed.** CI generates them again and fails if they differ, as
  it does for the Protobuf code and the OpenAPI files. Neither the app nor `identity` needs
  the other's tools to build.
- **Components use tokens, never raw colour values.** In Flutter they read them from the
  theme, on the sign-in pages from CSS variables.
- **Contrast is tested on the tokens,** in both themes: at least 4.5:1 for text (3:1 for
  large text) and 3:1 for graphics.

## Consequences

**Positive**

- One change reaches the app and the sign-in pages in the same commit.
- A colour that's hard to read fails a test before any screen uses it.
- A new theme or background is data, not code.

**Negative**

- A changed value shows up only after the generation step, so trying out colours is slower
  than editing Dart directly.
- Our own Dart template has to be maintained.
- The design canvas isn't connected: a value changed there is copied by hand.

**Follow-ups**

- Phase 5 Step 2: the tokens of the chosen look, for both themes.
- Phase 5 Step 4: the sign-in pages use them.
