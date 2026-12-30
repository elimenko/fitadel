import type { Logo } from './logo.ts';

/**
 * The background of the app's icon: which sky, and where its middle colour sits between the
 * top (0) and the lower end (1). For another background, change this line; a test says
 * whether the logo can still be seen on it.
 */
const ICON_SKY = { name: 'dark.evening', middle: 0.5 };

/** Android's icons are squares of 108, of which a phone shows what is between these lines */
const ICON = { size: 108, top: 18, bottom: 90 };

/** Gives the colour of a role, or of a part of a sky, as the file needs it */
type ColorOf = (name: string) => string;

const round = (value: number) => Number(value.toFixed(3));

/**
 * Where the logo goes in an icon: in the middle, and as large as fits into the circle of
 * 66 that is visible on every phone, with a little space around it.
 */
export function placeLogo({ width, height }: Logo) {
  const scale = round(62 / Math.hypot(width, height));
  return {
    scale,
    x: round((ICON.size - width * scale) / 2),
    y: round((ICON.size - height * scale) / 2),
  };
}

/** The colours of the icon's background from top to bottom */
export const iconSky = (colorOf: ColorOf) =>
  [
    { part: 'top', offset: 0 },
    { part: 'upper', offset: ICON_SKY.middle },
    { part: 'horizon', offset: 1 },
  ].map(({ part, offset }) => ({
    y: ICON.top + offset * (ICON.bottom - ICON.top),
    offset,
    color: colorOf(`${ICON_SKY.name}.${part}`),
  }));

const androidVector = (content: string) =>
  `<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="${ICON.size}dp"
    android:height="${ICON.size}dp"
    android:viewportWidth="${ICON.size}"
    android:viewportHeight="${ICON.size}">
${content}
</vector>
`;

/** The logo as Android draws it, on a transparent square */
export function androidLogo(logo: Logo, colorOf: ColorOf): string {
  const { scale, x, y } = placeLogo(logo);
  const lines = logo.lines.map(
    ({ role, d }) => `    <path
        android:pathData="${d}"
        android:strokeColor="${colorOf(role)}"
        android:strokeWidth="${logo.lineWidth}"
        android:strokeLineCap="round" />`,
  );

  return androidVector(`  <group
      android:scaleX="${scale}"
      android:scaleY="${scale}"
      android:translateX="${x}"
      android:translateY="${y}">
${lines.join('\n')}
  </group>`);
}

export function androidSky(colorOf: ColorOf): string {
  const colors = iconSky(colorOf).map(
    ({ offset, color }) =>
      `        <item android:offset="${offset}" android:color="${color}" />`,
  );

  return androidVector(`  <path android:pathData="M0 0h${ICON.size}v${ICON.size}H0z">
    <aapt:attr name="android:fillColor" xmlns:aapt="http://schemas.android.com/aapt">
      <gradient
          android:startX="0"
          android:startY="${ICON.top}"
          android:endX="0"
          android:endY="${ICON.bottom}">
${colors.join('\n')}
      </gradient>
    </aapt:attr>
  </path>`);
}

/** The logo for the tab of a browser: as large as a square allows, in the browser's theme */
export function tabIcon(
  { width, height, lineWidth, lines }: Logo,
  light: ColorOf,
  dark: ColorOf,
): string {
  const size = Math.max(width, height);
  const viewBox = [(width - size) / 2, (height - size) / 2, size, size];
  const paths = lines.map(
    ({ d }, index) => `  <path class="line-${index + 1}" d="${d}" />`,
  );
  const colors = (colorOf: ColorOf) =>
    lines
      .map(
        ({ role }, index) => `.line-${index + 1} { stroke: ${colorOf(role)} }`,
      )
      .join(' ');

  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${viewBox.join(' ')}" fill="none" stroke-width="${lineWidth}" stroke-linecap="round">
  <style>
    ${colors(light)}
    @media (prefers-color-scheme: dark) { ${colors(dark)} }
  </style>
${paths.join('\n')}
</svg>
`;
}
