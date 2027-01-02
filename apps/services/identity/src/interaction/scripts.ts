/**
 * What a page may run. The type of each script is its text, so a script that is put together
 * while a page is rendered, perhaps from what somebody has typed, doesn't compile.
 */
export type PageScript = typeof LINK_TOKEN_SCRIPT | typeof SHOW_PASSWORD_SCRIPT;

/**
 * For the pages that emailed links open (email confirmation, password reset). Emailed links
 * carry their token in the fragment
 * (`#token=…`), which browsers never send to a server: no access log, trace, gateway
 * or load balancer along the way can record it. This copies it into the form, enables
 * the button, and removes it from the address bar and the history. The page's language, in
 * the query, stays there for when somebody reloads it.
 */
export const LINK_TOKEN_SCRIPT = `
const token = new URLSearchParams(location.hash.slice(1)).get('token');
if (token) {
  document.getElementById('token').value = token;
  document.getElementById('submit').disabled = false;
  history.replaceState(null, '', location.pathname + location.search);
}
`;

/**
 * For the button in a password field. It shows what a person has typed or pasted there, and
 * nothing else: with a saved password, which the browser fills in, one press would be enough to
 * read it on any unlocked phone. Where no script notices the browser, the styles step in
 * (styles.ts).
 */
export const SHOW_PASSWORD_SCRIPT = `
const field = document.getElementById('password');
const button = document.getElementById('show-password');
const { autocomplete } = field;
const show = (shown) => {
  field.type = shown ? 'text' : 'password';
  // Browsers write what an ordinary field holds to the disk, but not with "off"
  field.autocomplete = shown ? 'off' : autocomplete;
  button.setAttribute('aria-pressed', shown);
};

// Whether all of it was typed since the field was last empty. A browser that fills something in
// says that it replaces the text, or nothing at all, and "undo" can bring that back
let typed = true;
field.addEventListener('input', ({ inputType }) => {
  typed = !field.value || (typed && /^(insert(?!Replacement)|delete)/.test(inputType));
  button.hidden = !typed;
  if (!typed) show(false);
});

button.hidden = false;
// The cursor stays in the field, and with it a phone's keyboard
button.addEventListener('mousedown', (event) => event.preventDefault());
button.addEventListener('click', () => show(field.type === 'password'));
// Sent as a password, so that the browser offers to save it as one
addEventListener('submit', () => show(false));
addEventListener('pagehide', () => show(false));
`;
