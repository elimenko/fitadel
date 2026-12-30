import { readFileSync } from 'node:fs';
import { iconSky, placeLogo } from './icon';
import { readLogo } from './logo';

const read = (file: string) =>
  readFileSync(new URL(`../${file}`, import.meta.url), 'utf8');

/** The value of a token such as `dark.evening.top`, in a group of a file */
function valueOf(file: string, group: string, name: string) {
  let node = JSON.parse(read(`tokens/${file}.tokens.json`))[group];
  for (const key of name.split('.')) node = node[key];
  return node.$value;
}

const skyColor = (name: string): string => valueOf('sky', 'sky', name).hex;

/** The icon always has the colours of the dark theme, which refer to the palette */
const roleColor = (role: string): string =>
  valueOf(
    'palette',
    'palette',
    valueOf('theme/dark', 'color', role).slice('{palette.'.length, -1),
  ).hex;

const channels = (hex: string) => [...Buffer.from(hex.slice(1), 'hex')];

/** WCAG 2.2, relative luminance */
function luminance(color: number[]) {
  const [r, g, b] = color
    .map((channel) => channel / 255)
    .map((c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a: number[], b: number[]) {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (light + 0.05) / (dark + 0.05);
}

/** The background at a height of the icon, blended from the colours above and below */
function skyAt(y: number) {
  const sky = iconSky(skyColor);
  const next = Math.max(
    1,
    sky.findIndex((color) => color.y >= y),
  );
  const [above, below] = [sky[next - 1], sky[next]];
  const share = (y - above.y) / (below.y - above.y);
  const from = channels(above.color);
  return channels(below.color).map(
    (channel, index) => from[index] + share * (channel - from[index]),
  );
}

describe("the app's icon", () => {
  const roles = Object.keys(
    JSON.parse(read('tokens/theme/dark.tokens.json')).color,
  );
  const logo = readLogo(read('logo/logo.svg'), roles);

  // WCAG 2.2, 1.4.11: 3:1 for graphics
  it.each(logo.lines)('shows the $role line from end to end', ({ role }) => {
    const { scale, y } = placeLogo(logo);
    const heights = Array.from({ length: 101 }, (_, percent) => percent / 100);
    const contrasts = heights.map((height) =>
      contrast(
        channels(roleColor(role)),
        skyAt(y + height * logo.height * scale),
      ),
    );

    expect(Math.min(...contrasts)).toBeGreaterThanOrEqual(3);
  });

  // Phones cut an icon of 108 to a circle, a square or anything in between, and all of
  // them show what is within 33 of its middle
  it('is complete in every shape', () => {
    const { scale, x, y } = placeLogo(logo);
    const [right, bottom] = [x + logo.width * scale, y + logo.height * scale];

    for (const corner of [
      [x, y],
      [right, y],
      [x, bottom],
      [right, bottom],
    ])
      expect(Math.hypot(corner[0] - 54, corner[1] - 54)).toBeLessThanOrEqual(
        33,
      );
  });
});
