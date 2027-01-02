import { createHash } from 'node:crypto';
import { DESIGN_TOKENS } from '../generated/design-tokens';
import { ASSETS_PATH } from './assets';

/**
 * The pages' only styles: inline, so that a page is readable before anything else has
 * loaded. Colours, text styles and distances are the app's (design tokens).
 */
export const STYLES = `${DESIGN_TOKENS}
@font-face {
  font-family: Manrope;
  src: url(${ASSETS_PATH}/manrope.woff2) format('woff2');
  font-weight: 200 800;
  font-display: swap;
}
@font-face {
  font-family: 'Google Sans';
  src: url(${ASSETS_PATH}/google-sans.woff2) format('woff2');
  font-weight: 500;
  font-display: swap;
}

* { box-sizing: border-box; margin: 0; }
body {
  min-height: 100vh;
  min-height: 100svh;
  padding: var(--space-lg) var(--space-xl) var(--space-xxl);
  background: var(--color-background);
  background-image: var(--sky);
  background-repeat: no-repeat;
  color: var(--color-text);
  font: var(--text-body);
}
@media (min-width: 600px) {
  body { display: grid; align-content: center; }
}
header, main { width: min(100%, 400px); margin: 0 auto; }
header {
  display: flex;
  align-items: center;
  gap: var(--space-sm);
  min-height: 48px;
  margin-bottom: calc(2 * var(--space-xxl));
  font: var(--text-heading);
}
header .action { margin-left: auto; }
/* A word that is wider than the screen breaks. Always, not only below: the browser inside
   other Android apps enlarges just the letters, and a media query doesn't notice that */
main { display: grid; gap: var(--space-xxl); overflow-wrap: anywhere; }
form { display: grid; gap: var(--space-lg); }
/* Few letters fit on a line, as on a zoomed page: long words are divided by the rules of
   their language */
@media (max-width: 16em) {
  main { hyphens: auto; }
}

.icon {
  flex: none;
  width: 20px;
  fill: none;
  stroke: currentColor;
  stroke-width: 1.9;
  stroke-linecap: round;
  stroke-linejoin: round;
}
.badge {
  display: grid;
  place-items: center;
  width: 64px;
  height: 64px;
  border-radius: 50%;
  background: var(--color-control-on-background);
}
.badge .icon { width: 28px; stroke-width: 1.6; }

h1 {
  font: var(--text-title);
  letter-spacing: var(--text-title-spacing);
  text-wrap: balance;
}
h1 + p { margin-top: calc(-1 * var(--space-md)); }
p { text-wrap: pretty; }
strong { font-weight: 600; }
.hint { font: var(--text-label); color: var(--color-text-soft); }
.links { text-align: center; }
.links .action { margin-bottom: var(--space-sm); }
a {
  color: inherit;
  font-weight: 600;
  text-decoration-color: var(--color-outline-strong);
  text-underline-offset: 4px;
  border-radius: 4px;
}
.action {
  display: inline-flex;
  align-items: center;
  min-height: 48px;
  font: var(--text-body-strong);
  text-decoration: none;
}
.action:hover { text-decoration: underline; }

.field { display: grid; gap: var(--space-sm); }
label { font: var(--text-label-strong); }
input {
  width: 100%;
  min-height: 48px;
  padding: var(--space-md);
  border: 1px solid var(--color-outline-strong);
  border-radius: var(--radius-small);
  background: var(--color-input);
  color: inherit;
  font: var(--text-field);
}
/* The button that shows a password stands in the field, at its end */
.field input, .show { grid-area: 2 / 1; }
#password { padding-right: 48px; }
/* Only what a person has typed can be shown (scripts.ts). What the browser fills in, or offers
   without telling the script, is marked: it's drawn as dots, and there is no button */
#password:autofill { -webkit-text-security: disc; }
#password:autofill + .show { display: none; }
/* Edge has a button of its own */
#password::-ms-reveal { display: none; }

button {
  width: 100%;
  min-height: 56px;
  margin: var(--space-sm) 0 4px;
  padding: var(--space-sm) var(--space-xxl);
  border: 1px solid transparent;
  border-radius: 999px;
  background: var(--color-accent);
  color: var(--color-on-accent);
  box-shadow: 0 4px var(--color-accent-edge);
  font: var(--text-button);
  cursor: pointer;
}
button:not(.google, .show, :disabled):hover {
  background: color-mix(in srgb, var(--color-accent), var(--color-accent-edge) 15%);
}
button:not(.google, .show, :disabled):active {
  transform: translateY(3px);
  box-shadow: 0 1px var(--color-accent-edge);
}
button:disabled {
  background: var(--color-control-on-background);
  color: var(--color-text-soft);
  box-shadow: none;
  cursor: default;
}
/* Google's own colours, font and spacing, from its branding guidelines */
.google {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
  min-height: 48px;
  margin: 0;
  border-color: #747775;
  background: #fff;
  color: #1f1f1f;
  box-shadow: none;
  font: 500 0.875rem/1.25rem 'Google Sans', system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  .google { border-color: #8e918f; background: #131314; color: #e3e3e3; }
}
.google:hover { border-color: currentColor; }
.show {
  justify-self: end;
  width: 48px;
  min-height: 0;
  margin: 0;
  padding: 0;
  border-radius: var(--radius-small);
  background: none;
  color: var(--color-text-soft);
  box-shadow: none;
}
.show:hover { color: var(--color-text); }
.show .icon { display: block; width: 22px; margin: auto; stroke-width: 1.7; }
.show[aria-pressed='false'] .strike { display: none; }

:focus-visible { outline: 2px solid var(--color-text); outline-offset: 2px; }
input:focus-visible { outline-offset: -1px; }
button:focus-visible { outline-offset: 4px; }
.show:focus-visible { outline-offset: -4px; }

.error {
  display: flex;
  align-items: start;
  gap: var(--space-sm);
  padding: var(--space-md);
  border: 1px solid var(--color-error);
  border-radius: var(--radius-small);
  background: var(--color-input);
}
.error .icon { color: var(--color-error); }

.or {
  display: flex;
  align-items: center;
  gap: var(--space-md);
  color: var(--color-text-soft);
  font: var(--text-label);
}
.or::before, .or::after { content: ''; flex: 1; border-top: 1px solid var(--color-outline); }
`;

/**
 * The Content Security Policy allows exactly this stylesheet, by its hash. What it says about
 * scripts depends on the page (Script in render.tsx).
 */
export const STYLES_HASH = `'sha256-${createHash('sha256').update(STYLES).digest('base64')}'`;
