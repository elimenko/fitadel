// Rules for the token files themselves. Contrast is tested on the generated colours, in
// libs/clients/design-system/test/contrast_test.dart.
import { readFileSync } from 'node:fs';

interface Token {
  $value: unknown;
  $description?: string;
}

/** The tokens of a file by name, as they are written: references are not resolved */
function read(file: string): Map<string, Token> {
  const url = new URL(`../tokens/${file}.tokens.json`, import.meta.url);
  const tokens = new Map<string, Token>();
  const collect = (node: object, path: string[]) => {
    if ('$value' in node) tokens.set(path.join('.'), node as Token);
    else
      for (const [key, child] of Object.entries(node))
        if (!key.startsWith('$')) collect(child, [...path, key]);
  };
  collect(JSON.parse(readFileSync(url, 'utf8')), []);
  return tokens;
}

const dark = read('theme/dark');
const light = read('theme/light');
const darkPlain = read('theme/dark-plain');
const lightPlain = read('theme/light-plain');

describe('base colours', () => {
  it.each(['palette', 'sky'])('match their hex value in %s', (file) => {
    const colors = [...read(file)].flatMap(([name, { $value }]) =>
      $value !== null && typeof $value === 'object' && 'hex' in $value
        ? [{ name, ...($value as { components: number[]; hex: string }) }]
        : [],
    );

    expect(colors.length).toBeGreaterThan(0);
    expect(colors.map(({ name, components }) => [name, components])).toEqual(
      colors.map(({ name, hex }) => [
        name,
        [...Buffer.from(hex.slice(1), 'hex')].map((byte) =>
          Number((byte / 255).toFixed(4)),
        ),
      ]),
    );
  });

  it('are all used by a theme', () => {
    const used = new Set(
      [dark, light, darkPlain, lightPlain].flatMap((theme) =>
        [...theme.values()].map(({ $value }) => $value),
      ),
    );

    expect(
      [...read('palette').keys()].filter((name) => !used.has(`{${name}}`)),
    ).toEqual([]);
  });
});

describe('themes', () => {
  it.each([
    ['dark', dark],
    ['light', light],
    ['dark-plain', darkPlain],
    ['light-plain', lightPlain],
  ])('%s only refers to base colours', (_, theme) => {
    const palette = read('palette');

    expect(
      [...theme].filter(
        ([, { $value }]) => !palette.has(String($value).slice(1, -1)),
      ),
    ).toEqual([]);
  });

  it('have the same roles, dark and light', () => {
    expect([...light.keys()].sort()).toEqual([...dark.keys()].sort());
  });

  it('change known roles only when plain', () => {
    const roles = [...darkPlain.keys(), ...lightPlain.keys()];

    expect(roles.filter((role) => !dark.has(role))).toEqual([]);
  });

  it('describe every role, in the dark theme', () => {
    expect([...dark].filter(([, { $description }]) => !$description)).toEqual(
      [],
    );
  });
});
