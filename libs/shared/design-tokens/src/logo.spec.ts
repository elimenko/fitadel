import { readFileSync } from 'node:fs';
import { readLogo } from './logo';

const read = (file: string) =>
  readFileSync(new URL(`../${file}`, import.meta.url), 'utf8');
const real = read('logo/logo.svg');
const roles = Object.keys(
  JSON.parse(read('tokens/theme/dark.tokens.json')).color,
);

describe('the logo', () => {
  it('has only lines in colours of the themes', () => {
    const logo = readLogo(real, roles);

    expect(logo.lines.map(({ role }) => role)).toEqual(['burned', 'accent']);
    expect(logo).toMatchObject({ width: 36, height: 20, lineWidth: 5 });
  });

  it('finds a role of several words', () => {
    const svg = real.replace('--color-burned', '--color-text-soft');

    expect(readLogo(svg, roles).lines[0].role).toBe('textSoft');
  });

  // Each of them would be missing or wrong in some of the generated files
  it.each([
    ['a filled shape', '<path stroke', '<path fill="red" stroke', '"fill"'],
    ['another element', '</svg>', '<circle r="4" /></svg>', '<circle'],
    ['a colour as a value', 'var(--color-burned)', '#ff5a3c', '#ff5a3c'],
    ['an unknown role', '--color-burned', '--color-fire', '--color-fire'],
    ['a line of its own width', 'd="M3', 'stroke-width="2" d="M3', 'width'],
    ['square ends', '"round"', '"square"', 'round ends'],
    ['an arc Android misreads', '0 0 1 29.2 0', '0 0129.2 0', 'numbers'],
    ['an arc with a wrong flag', '0 0 1 29.2 0', '0 2 1 29.2 0', 'flags'],
    ['a path that starts nowhere', 'd="M3.4 17a', 'd="a', 'is none'],
    ['a path without a shape', /d="M3[^"]*"/, 'd=""', 'is none'],
    ['a word in a path', '29.2 0"', '29.2 0 banana"', 'unknown "b"'],
    ['a line without a width', 'width="5"', 'width="-5"', 'stroke-width'],
  ])('stops for %s', (_, from, to, message) => {
    const svg = real.replace(from, to);

    expect(svg).not.toBe(real);
    expect(() => readLogo(svg, roles)).toThrow(message);
  });
});
