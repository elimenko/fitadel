import { LOGO } from '../generated/logo';

/** Fitadel's logo. Its drawing is in libs/shared/design-tokens/logo. */
export function Logo() {
  return (
    <svg
      viewBox={LOGO.viewBox}
      width={36}
      fill="none"
      strokeWidth={LOGO.strokeWidth}
      strokeLinecap="round"
      aria-hidden="true"
    >
      {LOGO.lines.map(({ stroke, d }) => (
        <path key={d} stroke={stroke} d={d} />
      ))}
    </svg>
  );
}
