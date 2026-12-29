/**
 * Fitadel's logo: the arcs of the diary, for what was burned and what was eaten so far.
 * Its shape, size and colours are all here, so a new logo only replaces this drawing.
 */
export function Logo() {
  return (
    <svg
      viewBox="0 0 36 20"
      width={36}
      fill="none"
      strokeWidth={5}
      strokeLinecap="round"
      aria-hidden="true"
    >
      <path stroke="var(--color-burned)" d="M3.4 17a14.6 14.6 0 0 1 29.2 0" />
      <path stroke="var(--color-accent)" d="M10.8 17a7.2 7.2 0 0 1 9.7-6.8" />
    </svg>
  );
}
