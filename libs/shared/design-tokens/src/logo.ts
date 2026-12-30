/** The logo: lines of one width with round ends, each in the colour of a role */
export type Logo = {
  width: number;
  height: number;
  lineWidth: number;
  /** From back to front; `d` is written like the attribute of an SVG path */
  lines: { role: string; d: string }[];
};

function stop(problem: string): never {
  throw new Error(
    `logo.svg ${problem}. The README of design-tokens says what it may contain.`,
  );
}

/** The attributes of a tag, which must be exactly the expected ones */
function read(tag: string, written: string, expected: string[]) {
  const attributes = new Map<string, string>();
  const rest = written.replace(
    /([\w:-]+)="([^"]*)"/g,
    (_, name: string, value: string) => {
      attributes.set(name, value);
      return '';
    },
  );
  if (rest.trim()) stop(`has a <${tag}> that can't be read: ${written.trim()}`);
  for (const name of attributes.keys())
    if (!expected.includes(name)) stop(`has "${name}" on its <${tag}>`);

  return (name: string) =>
    attributes.get(name) ?? stop(`has no "${name}" on its <${tag}>`);
}

/** How many numbers follow each command of a path, or a multiple of it */
const COMMANDS: Record<string, number> = {
  M: 2,
  L: 2,
  H: 1,
  V: 1,
  C: 6,
  S: 4,
  Q: 4,
  T: 2,
  A: 7,
  Z: 0,
};

/**
 * Browsers draw a path up to its first mistake, and understand an arc whose two flags have no
 * space after them, as tools that shrink SVG files write it. Android draws neither.
 */
function checkPath(d: string) {
  if (!/^\s*m[a-z\d\s.,-]+$/i.test(d)) stop(`has a path that is none: "${d}"`);

  for (const [part, command, written] of d.matchAll(/([a-z])([^a-z]*)/gi)) {
    const count = COMMANDS[command.toUpperCase()];
    if (count === undefined) stop(`has an unknown "${command}" in a path`);

    const numbers = written.match(/-?(\d+\.?\d*|\.\d+)/g) ?? [];
    const isComplete = count
      ? numbers.length > 0 && numbers.length % count === 0
      : numbers.length === 0;
    if (!isComplete)
      stop(`has too many or too few numbers in "${part.trim()}"`);
    if (
      command.toUpperCase() === 'A' &&
      numbers.some(
        (flag, index) => [3, 4].includes(index % 7) && !/^[01]$/.test(flag),
      )
    )
      stop(`has flags that are not 0 or 1 in "${part.trim()}"`);
  }
}

/**
 * Reads the drawing of the logo. Every other picture of it is made from the result, so
 * whatever isn't understood is an error: it would be missing in all of them.
 */
export function readLogo(svg: string, roles: Iterable<string>): Logo {
  const [, root, content] =
    /^<svg([^>]*)>(.*)<\/svg>$/s.exec(svg.replace(/<!--.*?-->/gs, '').trim()) ??
    stop('is not an <svg>');

  const attribute = read('svg', root, [
    'xmlns',
    'viewBox',
    'fill',
    'stroke-width',
    'stroke-linecap',
  ]);
  if (attribute('fill') !== 'none' || attribute('stroke-linecap') !== 'round')
    stop('has something else than lines with round ends');
  const [x, y, width, height] = attribute('viewBox').split(' ').map(Number);
  if (x !== 0 || y !== 0 || !(width > 0) || !(height > 0))
    stop('has a "viewBox" that is not "0 0 width height"');
  const lineWidth = Number(attribute('stroke-width'));
  if (!(lineWidth > 0)) stop('has a "stroke-width" that is not a size');

  const known = new Set(roles);
  const lines: Logo['lines'] = [];
  const rest = content.replace(/<path([^>]*)\/>/g, (_, written: string) => {
    const attribute = read('path', written, ['stroke', 'd']);
    const role = /^var\(--color-([a-z-]+)\)$/
      .exec(attribute('stroke'))?.[1]
      .replace(/-([a-z])/g, (_, letter: string) => letter.toUpperCase());
    if (!role || !known.has(role))
      stop(`has a colour that is not a role: ${attribute('stroke')}`);
    checkPath(attribute('d'));
    lines.push({ role, d: attribute('d') });
    return '';
  });
  if (rest.trim()) stop(`has something else than paths: ${rest.trim()}`);
  if (!lines.length) stop('is empty');

  return { width, height, lineWidth, lines };
}
