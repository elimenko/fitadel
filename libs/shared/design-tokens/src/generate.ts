// Writes the design tokens as Dart for the app (ADR-0017). Run it through Nx:
// `pnpm nx tokens-generate shared-design-tokens`. Node.js runs TypeScript as it is, by
// leaving the types out, so there is nothing to build.
import { mkdir, writeFile } from 'node:fs/promises';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import StyleDictionary from 'style-dictionary';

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
    platforms: { dart: { transforms: [] } },
  });
  const { allTokens } = await dictionary.getPlatformTokens('dart');
  return new Map(
    allTokens
      .filter(({ path }) => path[0] === group)
      .map(({ path, $value, $description }) => [
        path.slice(1).join('.'),
        { value: $value, description: $description },
      ]),
  );
}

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

function dartOf(tokens: Tokens, name: string): string {
  const token = tokens.get(name);
  if (!token) throw new Error(`There is no token "${name}"`);
  return toDart(token.value);
}

/** One line of Dart per token, or a few, with its description above */
const each = (tokens: Tokens, write: (name: string, token: Token) => string) =>
  [...tokens]
    .map(([name, token]) => {
      const comment = token.description ? `  /// ${token.description}\n` : '';
      return `${comment}  ${write(name, token)}`;
    })
    .join('\n');

/** The same line for every name */
const repeat = (names: Iterable<string>, write: (name: string) => string) =>
  [...names].map((name) => `    ${write(name)}`).join('\n');

async function colors(): Promise<string> {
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

async function skies(): Promise<string> {
  const tokens = await read('sky', ['sky']);
  const daytimes = ['morning', 'midday', 'evening', 'night'];
  const sky = (scheme: string, daytime: string) => {
    const color = (name: string) =>
      dartOf(tokens, `${scheme}.${daytime}.${name}`);
    const glow = (name: string) =>
      dartOf(tokens, `shape.glow.${daytime}.${name}`);
    return `Daytime.${daytime}: AppSky(
      colors: [${['top', 'upper', 'horizon', 'bottom'].map(color).join(', ')}],
      glow: ${color('glow')},
      glowCenter: (x: ${glow('x')}, y: ${glow('y')}),
      glowSize: Size(${glow('width')}, ${glow('height')}),
    ),`;
  };
  const stops = ['upper', 'horizon', 'bottom'].map((name) =>
    dartOf(tokens, `shape.${name}`),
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
${repeat(daytimes, (daytime) => sky(scheme, daytime))}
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

const textStyles = await read('text', ['text']);
const classes = [
  await colors(),
  await skies(),
  constants(
    'AppSpacing',
    'Distances inside and between components',
    await read('space', ['layout']),
  ),
  constants(
    'AppRadii',
    'Rounding of corners. Buttons are fully round, so they need none of these',
    await read('radius', ['layout']),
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

const file = pathTo('../../../app/design-system/lib/src/generated/tokens.dart');
await mkdir(dirname(file), { recursive: true });
await writeFile(
  file,
  `// GENERATED from libs/shared/design-tokens: change the JSON files there and run
// \`pnpm nx tokens-generate shared-design-tokens\`.
// dart format off
// ignore_for_file: type=lint

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

${classes.join('\n\n')}
`,
);
