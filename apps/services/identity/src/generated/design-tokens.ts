// GENERATED from libs/shared/design-tokens: change the files there and run
// `pnpm nx tokens-generate design-tokens`.

/** The design tokens as CSS variables, in the light and in the dark theme */
export const DESIGN_TOKENS = `
:root {
  color-scheme: light dark;
  --color-background: rgb(245 249 251);
  --color-text: rgb(19 32 46);
  --color-text-soft: rgb(67 83 98);
  --color-surface: rgb(255 255 255 / 0.7);
  --color-divider: rgb(19 32 46 / 0.1);
  --color-navigation: rgb(255 255 255 / 0.86);
  --color-accent: rgb(255 196 92);
  --color-on-accent: rgb(58 34 5);
  --color-accent-edge: rgb(211 145 47);
  --color-selected: rgb(19 32 46);
  --color-on-selected: rgb(255 255 255);
  --color-control: rgb(19 32 46 / 0.08);
  --color-control-on-background: rgb(255 255 255 / 0.62);
  --color-input: rgb(255 255 255 / 0.9);
  --color-well: rgb(19 32 46 / 0.08);
  --color-outline: rgb(19 32 46 / 0.14);
  --color-outline-strong: rgb(19 32 46 / 0.58);
  --color-error: rgb(163 25 14);
  --color-protein: rgb(204 61 152);
  --color-carbs: rgb(214 156 0);
  --color-fat: rgb(42 116 204);
  --color-fibre: rgb(31 138 76);
  --color-unknown-nutrients: rgb(19 32 46 / 0.52);
  --color-burned: rgb(217 58 31);
  --color-burned-start: rgb(232 96 42);
  --color-burned-end: rgb(207 42 26);
  --color-track: rgb(19 32 46 / 0.34);
  --color-groove: rgb(255 255 255 / 0.85);
  --color-rim: rgb(255 255 255 / 0.85);
  --color-stripe: rgb(255 255 255 / 0.72);
  --color-balance: rgb(19 32 46 / 0.6);
  --color-veil: rgb(255 255 255 / 0.24);
  --sky-top: rgb(166 218 241);
  --sky-upper: rgb(205 237 248);
  --sky-horizon: rgb(230 246 251);
  --sky-bottom: rgb(245 249 251);
  --sky-glow: rgb(255 255 255 / 0.75);
  --sky:
    radial-gradient(360px 255px at 82% -30px, var(--sky-glow), transparent),
    linear-gradient(var(--sky-top), var(--sky-upper) 220px, var(--sky-horizon) 450px, var(--sky-bottom) 760px);
  --space-xs: 4px;
  --space-sm: 8px;
  --space-md: 12px;
  --space-lg: 16px;
  --space-xl: 20px;
  --space-xxl: 24px;
  --radius-small: 12px;
  --radius-card: 22px;
  --radius-sheet: 28px;
  --text-display: 200 5rem/1 Manrope, system-ui, sans-serif;
  --text-display-spacing: -0.03em;
  --text-display-small: 200 3.375rem/1.1111 Manrope, system-ui, sans-serif;
  --text-display-small-spacing: -0.02em;
  --text-title: 500 1.875rem/1.2 Manrope, system-ui, sans-serif;
  --text-title-spacing: -0.01em;
  --text-figure-large: 300 1.75rem/1.2143 Manrope, system-ui, sans-serif;
  --text-figure: 300 1.375rem/1.2727 Manrope, system-ui, sans-serif;
  --text-heading: 600 1.125rem/1.3333 Manrope, system-ui, sans-serif;
  --text-button: 700 1.0625rem/1.4118 Manrope, system-ui, sans-serif;
  --text-field: 500 1.0625rem/1.2941 Manrope, system-ui, sans-serif;
  --text-body: 400 0.9375rem/1.3333 Manrope, system-ui, sans-serif;
  --text-body-strong: 600 0.9375rem/1.3333 Manrope, system-ui, sans-serif;
  --text-label: 400 0.8125rem/1.3846 Manrope, system-ui, sans-serif;
  --text-label-strong: 600 0.8125rem/1.3846 Manrope, system-ui, sans-serif;
  --text-caption: 500 0.75rem/1.3333 Manrope, system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
:root {
  --color-background: rgb(7 16 26);
  --color-text: rgb(255 255 255);
  --color-text-soft: rgb(213 221 230);
  --color-surface: rgb(255 255 255 / 0.09);
  --color-divider: rgb(255 255 255 / 0.12);
  --color-navigation: rgb(5 9 17 / 0.6);
  --color-accent: rgb(255 213 150);
  --color-on-accent: rgb(58 34 5);
  --color-accent-edge: rgb(196 138 69);
  --color-selected: rgb(255 255 255);
  --color-on-selected: rgb(10 61 85);
  --color-control: rgb(255 255 255 / 0.14);
  --color-control-on-background: rgb(255 255 255 / 0.14);
  --color-input: rgb(5 9 17 / 0.42);
  --color-well: rgb(5 9 17 / 0.42);
  --color-outline: rgb(255 255 255 / 0.2);
  --color-outline-strong: rgb(255 255 255 / 0.6);
  --color-error: rgb(255 180 171);
  --color-protein: rgb(249 144 196);
  --color-carbs: rgb(245 218 117);
  --color-fat: rgb(124 185 248);
  --color-fibre: rgb(109 201 125);
  --color-unknown-nutrients: rgb(255 255 255 / 0.55);
  --color-burned: rgb(255 90 60);
  --color-burned-start: rgb(255 125 72);
  --color-burned-end: rgb(255 67 56);
  --color-track: rgb(255 255 255 / 0.34);
  --color-groove: rgb(5 9 17 / 0.5);
  --color-rim: rgb(5 9 17 / 0);
  --color-stripe: rgb(5 9 17 / 0.66);
  --color-balance: rgb(255 255 255 / 0.75);
  --color-veil: rgb(5 9 17 / 0.24);
  --sky-top: rgb(9 89 125);
  --sky-upper: rgb(0 74 95);
  --sky-horizon: rgb(7 42 59);
  --sky-bottom: rgb(7 16 26);
  --sky-glow: rgb(135 220 243 / 0.36);
}
}
`;

/** The colour of the browser's bar in each theme: that of the sky right below it */
export const BAR_COLORS = {
  light: '#A6DAF1',
  dark: '#09597D',
};
