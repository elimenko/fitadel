// Writes the design tokens and the logo for the app and the sign-in pages (ADR-0017). Run
// it through Nx: `pnpm nx tokens-generate design-tokens`. Node.js runs TypeScript as it is,
// by leaving the types out, so there is nothing to build, and imports need their `.ts`.
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import StyleDictionary from 'style-dictionary';
import { androidLogo, androidSky, tabIcon } from './icon.ts';
import { readLogo } from './logo.ts';

type Color = { components: number[]; alpha?: number };
type Dimension = { value: number; unit: 'px' };
type TextStyle = {
  fontFamily: string;
  fontSize: Dimension;
  fontWeight: number;
  letterSpacing: Dimension;
  lineHeight: number;
};
type Token = {
  value: Color | Dimension | TextStyle | number;
  description?: string;
};
type Tokens = Map<string, Token>;

const pathTo = (relative: string) =>
  fileURLToPath(new URL(relative, import.meta.url));

/** The tokens of a group by name. Values in the `changes` files replace those in `files`. */
async function read(
  group: string,
  files: string[],
  changes: string[] = [],
): Promise<Tokens> {
  const paths = (names: string[]) =>
    names.map((name) => pathTo(`../tokens/${name}.tokens.json`));
  const dictionary = new StyleDictionary({
    include: paths(files),
    source: paths(changes),
    platforms: { any: { transforms: [] } },
  });
  const { allTokens } = await dictionary.getPlatformTokens('any');
  return new Map(
    allTokens
      .filter(({ path }) => path[0] === group)
      .map(({ path, $value, $description }) => [
        path.slice(1).join('.'),
        { value: $value, description: $description },
      ]),
  );
}

// The plain themes are the ones with a sky, with some of the colours changed
const dark = await read('color', ['palette', 'theme/dark']);
const themes = {
  dark,
  darkPlain: await read(
    'color',
    ['palette', 'theme/dark'],
    ['theme/dark-plain'],
  ),
  light: await read('color', ['palette', 'theme/light']),
  lightPlain: await read(
    'color',
    ['palette', 'theme/light'],
    ['theme/light-plain'],
  ),
};
const sky = await read('sky', ['sky']);
const spacing = await read('space', ['layout']);
const radii = await read('radius', ['layout']);
const textStyles = await read('text', ['text']);
const logo = readLogo(
  await readFile(pathTo('../logo/logo.svg'), 'utf8'),
  dark.keys(),
);

function valueOf(tokens: Tokens, name: string): Token['value'] {
  const token = tokens.get(name);
  if (!token) throw new Error(`There is no token "${name}"`);
  return token.value;
}

/** A colour as #RRGGBB, which has no place for how see-through it is */
function toHex(tokens: Tokens, name: string): string {
  const value = valueOf(tokens, name);
  if (typeof value !== 'object' || !('components' in value))
    throw new Error(`"${name}" is not a colour`);
  if ((value.alpha ?? 1) < 1)
    throw new Error(`"${name}" is see-through, so an icon can't have it`);
  const bytes = value.components.map((part) => Math.round(part * 255));
  return `#${Buffer.from(bytes).toString('hex').toUpperCase()}`;
}

/** Writes a file that says where it comes from; the path starts at the repository root */
async function writeGenerated(relative: string, content: string) {
  const file = pathTo(`../../../../${relative}`);
  const origin = [
    'GENERATED from libs/shared/design-tokens: change the files there and run',
    '`pnpm nx tokens-generate design-tokens`.',
  ];
  const comment = /\.(xml|svg)$/.test(file)
    ? `<!-- ${origin.join('\n     ')} -->`
    : `// ${origin.join('\n// ')}`;
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, `${comment}\n${content}`);
}

// Dart

/** A token's value as a Dart expression */
function toDart(value: Token['value']): string {
  if (typeof value === 'number')
    return Number.isInteger(value) ? `${value}.0` : `${value}`;
  if ('unit' in value) return toDart(value.value);
  if ('components' in value) {
    const parts = [value.alpha ?? 1, ...value.components];
    const bytes = Buffer.from(parts.map((part) => Math.round(part * 255)));
    return `Color(0x${bytes.toString('hex').toUpperCase()})`;
  }
  // Even leading centres text in its line, as CSS does
  return `TextStyle(
    package: 'fitadel_design_system',
    fontFamily: '${value.fontFamily}',
    fontSize: ${toDart(value.fontSize)},
    fontWeight: FontWeight.w${value.fontWeight},
    letterSpacing: ${toDart(value.letterSpacing)},
    height: ${toDart(value.lineHeight)},
    leadingDistribution: TextLeadingDistribution.even,
  )`;
}

const dartOf = (tokens: Tokens, name: string) => toDart(valueOf(tokens, name));

/** One line of Dart per token, or a few, with its description above */
const each = (tokens: Tokens, write: (name: string, token: Token) => string) =>
  [...tokens]
    .map(([name, token]) => {
      const comment = token.description ? `  /// ${token.description}\n` : '';
      return `${comment}  ${write(name, token)}`;
    })
    .join('\n');

/** The same line for every name, or for anything else */
const repeat = <T>(names: Iterable<T>, write: (name: T) => string) =>
  [...names].map((name) => `    ${write(name)}`).join('\n');

function colors(): string {
  const roles = [...dark.keys()];

  return `/// Colours by role. Components read them from the theme: \`context.colors\`.
@immutable
final class const AppColors({
${each(dark, (role) => `required final Color ${role},`)}
}) {
${Object.entries(themes)
  .map(
    ([theme, tokens]) => `  static const ${theme} = AppColors(
${repeat(roles, (role) => `${role}: ${dartOf(tokens, role)},`)}
  );
`,
  )
  .join('\n')}
  /// Every colour by the name of its role, for the playground
  Map<String, Color> get byRole => {
${repeat(roles, (role) => `'${role}': ${role},`)}
  };

  /// The colours on the way from one theme to another
  static AppColors lerp(AppColors a, AppColors b, double t) => AppColors(
${repeat(roles, (role) => `${role}: Color.lerp(a.${role}, b.${role}, t)!,`)}
  );
}`;
}

function skies(): string {
  const daytimes = ['morning', 'midday', 'evening', 'night'];
  const appSky = (scheme: string, daytime: string) => {
    const color = (name: string) => dartOf(sky, `${scheme}.${daytime}.${name}`);
    const glow = (name: string) => dartOf(sky, `shape.glow.${daytime}.${name}`);
    return `Daytime.${daytime}: AppSky(
      colors: [${['top', 'upper', 'horizon', 'bottom'].map(color).join(', ')}],
      glow: ${color('glow')},
      glowCenter: (x: ${glow('x')}, y: ${glow('y')}),
      glowSize: Size(${glow('width')}, ${glow('height')}),
    ),`;
  };
  const stops = ['upper', 'horizon', 'bottom'].map((name) =>
    dartOf(sky, `shape.${name}`),
  );

  return `/// The parts of a day that have a sky of their own
enum Daytime { ${daytimes.join(', ')} }

/// A sky: colours from top to bottom, and the glow of the sun or the moon
@immutable
final class const AppSky({
  /// One colour for each of the [stops]
  required final List<Color> colors,

  /// The colour in the centre of the glow, which fades out towards its edge
  required final Color glow,

  /// \`x\` is a share of the width, \`y\` is in logical pixels
  required final ({double x, double y}) glowCenter,

  /// How far the glow reaches from its centre
  required final Size glowSize,
}) {
  /// Where the colours sit, in logical pixels from the top
  static const stops = [0.0, ${stops.join(', ')}];

${['dark', 'light']
  .map(
    (scheme) => `  static const Map<Daytime, AppSky> ${scheme} = {
${repeat(daytimes, (daytime) => appSky(scheme, daytime))}
  };
`,
  )
  .join('\n')}}`;
}

const constants = (
  name: string,
  description: string,
  tokens: Tokens,
  extra = '',
) =>
  `/// ${description}
abstract final class ${name} {
${each(tokens, (token, { value }) => `static const ${token} = ${toDart(value)};`)}
${extra}}`;

const classes = [
  colors(),
  skies(),
  constants('AppSpacing', 'Distances inside and between components', spacing),
  constants(
    'AppRadii',
    'Rounding of corners. Buttons are fully round, so they need none of these',
    radii,
  ),
  constants(
    'AppTextStyles',
    'Text styles by role. They have no colour: text takes it from its surroundings',
    textStyles,
    `
  /// Every text style by the name of its role, for the playground
  static const byRole = {
${repeat(textStyles.keys(), (role) => `'${role}': ${role},`)}
  };
`,
  ),
];

await writeGenerated(
  'libs/clients/design-system/lib/src/generated/tokens.dart',
  `// dart format off
// ignore_for_file: type=lint

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

${classes.join('\n\n')}
`,
);

// CSS

/** A token's value in CSS */
function toCss(value: Token['value']): string {
  if (typeof value === 'number') return `${value}`;
  if ('unit' in value) return `${value.value}${value.unit}`;
  if ('components' in value) {
    const channels = value.components.map((part) => Math.round(part * 255));
    const alpha = value.alpha === undefined ? '' : ` / ${value.alpha}`;
    return `rgb(${channels.join(' ')}${alpha})`;
  }
  // In rem, to follow the text size people set in their browser
  return `${value.fontWeight} ${value.fontSize.value / 16}rem/${value.lineHeight} ${value.fontFamily}, system-ui, sans-serif`;
}

/** The variable of a token: `--color-text-soft` for the colour `textSoft` */
const variableOf = (group: string, name: string) =>
  `--${group}-${name.replace(/[A-Z]/g, '-$&').toLowerCase()}`;

/** One line of CSS per token, or two */
const variables = (group: string, tokens: Tokens) =>
  [...tokens]
    .map(([name, { value }]) => {
      const variable = variableOf(group, name);
      const lines = [`  ${variable}: ${toCss(value)};`];
      // CSS sets the distance between letters apart from the font
      if (typeof value === 'object' && 'fontSize' in value) {
        const spacing = value.letterSpacing.value / value.fontSize.value;
        if (spacing) lines.push(`  ${variable}-spacing: ${spacing}em;`);
      }
      return lines.join('\n');
    })
    .join('\n');

/** Always midday: the server doesn't know what time it is for the person */
const cssSky = (scheme: 'dark' | 'light'): Tokens =>
  new Map(
    ['top', 'upper', 'horizon', 'bottom', 'glow'].map((name) => [
      name,
      { value: valueOf(sky, `${scheme}.midday.${name}`) },
    ]),
  );
const shape = (name: string) => toCss(valueOf(sky, `shape.${name}`));
const glowX = Number(valueOf(sky, 'shape.glow.midday.x')) * 100;

// The dark theme changes the variables instead of using light-dark() in their values:
// the last Chrome for Android 7 doesn't know that function
await writeGenerated(
  'apps/services/identity/src/generated/design-tokens.ts',
  `
/** The design tokens as CSS variables, in the light and in the dark theme */
export const DESIGN_TOKENS = \`
:root {
  color-scheme: light dark;
${variables('color', themes.light)}
${variables('sky', cssSky('light'))}
  --sky:
    radial-gradient(${shape('glow.midday.width')} ${shape('glow.midday.height')} at ${glowX}% ${shape('glow.midday.y')}, var(--sky-glow), transparent),
    linear-gradient(var(--sky-top), var(--sky-upper) ${shape('upper')}, var(--sky-horizon) ${shape('horizon')}, var(--sky-bottom) ${shape('bottom')});
${variables('space', spacing)}
${variables('radius', radii)}
${variables('text', textStyles)}
}
@media (prefers-color-scheme: dark) {
:root {
${variables('color', themes.dark)}
${variables('sky', cssSky('dark'))}
}
}
\`;

/** The colour of the browser's bar in each theme: that of the sky right below it */
export const BAR_COLORS = {
  light: '${toHex(sky, 'light.midday.top')}',
  dark: '${toHex(sky, 'dark.midday.top')}',
};
`,
);

// The logo

const inDark = (role: string) => toHex(dark, role);
const inLight = (role: string) => toHex(themes.light, role);

const resources = 'apps/clients/app/android/app/src/generated/res';
const resourceName = (role: string) =>
  role.replace(/[A-Z]/g, '_$&').toLowerCase();

// Android's icon is the same in both themes
await writeGenerated(
  `${resources}/drawable/ic_launcher_foreground.xml`,
  androidLogo(logo, inDark),
);
await writeGenerated(
  `${resources}/drawable/ic_launcher_background.xml`,
  androidSky((name) => toHex(sky, name)),
);

// The start screen has the phone's theme: Android picks one of the files with colours
await writeGenerated(
  `${resources}/drawable/start_logo.xml`,
  androidLogo(logo, (role) => `@color/${resourceName(role)}`),
);
for (const [folder, colorOf] of [
  ['values', inLight],
  ['values-night', inDark],
] as const) {
  const roles = new Set(['background', ...logo.lines.map(({ role }) => role)]);
  await writeGenerated(
    `${resources}/${folder}/colors.xml`,
    `<resources>
${repeat(roles, (role) => `<color name="${resourceName(role)}">${colorOf(role)}</color>`)}
</resources>
`,
  );
}

for (const file of [
  'apps/clients/app/web/icon.svg',
  'apps/services/identity/src/assets/icon.svg',
])
  await writeGenerated(file, tabIcon(logo, inLight, inDark));

await writeGenerated(
  'libs/clients/design-system/lib/src/generated/logo.dart',
  `// dart format off
// ignore_for_file: type=lint

import 'dart:ui';

import 'package:fitadel_design_system/src/generated/tokens.dart';

/// Fitadel's logo: lines with round ends
abstract final class Logo {
  static const size = Size(${toDart(logo.width)}, ${toDart(logo.height)});
  static const lineWidth = ${toDart(logo.lineWidth)};

  /// The lines from back to front, each as the \`d\` of an SVG path
  static List<(Color, String)> lines(AppColors colors) => [
${repeat(logo.lines, ({ role, d }) => `(colors.${role}, '${d}'),`)}
  ];
}
`,
);

const logoOnPages = {
  viewBox: `0 0 ${logo.width} ${logo.height}`,
  strokeWidth: logo.lineWidth,
  lines: logo.lines.map(({ role, d }) => ({
    stroke: `var(${variableOf('color', role)})`,
    d,
  })),
};

await writeGenerated(
  'apps/services/identity/src/generated/logo.ts',
  `
/** Fitadel's logo: lines with round ends, in the colours of the page's theme */
export const LOGO = ${JSON.stringify(logoOnPages, null, 2)};
`,
);
