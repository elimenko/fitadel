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

/**
 * Browsers understand an arc whose two flags have no space after them, as tools that shrink
 * SVG files write it. Android would draw something else, or nothing.
 */
function checkArcs(d: string) {
  for (const [arc, written] of d.matchAll(/a([^a-z]*)/gi)) {
    const numbers = written.match(/-?(\d+\.?\d*|\.\d+)/g) ?? [];
    if (numbers.length % 7)
      stop(`has an arc without spaces around its flags: ${arc}`);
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
  if (x !== 0 || y !== 0 || !width || !height)
    stop('has a "viewBox" that is not "0 0 width height"');
  const lineWidth = Number(attribute('stroke-width'));
  if (!lineWidth) stop('has a "stroke-width" that is not a number');

  const known = new Set(roles);
  const lines: Logo['lines'] = [];
  const rest = content.replace(/<path([^>]*)\/>/g, (_, written: string) => {
    const attribute = read('path', written, ['stroke', 'd']);
    const role = /^var\(--color-([a-z-]+)\)$/
      .exec(attribute('stroke'))?.[1]
      .replace(/-([a-z])/g, (_, letter: string) => letter.toUpperCase());
    if (!role || !known.has(role))
      stop(`has a colour that is not a role: ${attribute('stroke')}`);
    checkArcs(attribute('d'));
    lines.push({ role, d: attribute('d') });
    return '';
  });
  if (rest.trim()) stop(`has something else than paths: ${rest.trim()}`);
  if (!lines.length) stop('is empty');

  return { width, height, lineWidth, lines };
}
