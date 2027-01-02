import { Script, runInNewContext } from 'node:vm';
import { LINK_TOKEN_SCRIPT, SHOW_PASSWORD_SCRIPT } from './scripts';

/** Runs the script on a page that was opened at this address, and says what it leaves */
function openedAt(address: string) {
  const { pathname, search, hash } = new URL(address);
  const token = { value: '' };
  const submit = { disabled: true };
  let shown = pathname + search + hash;
  runInNewContext(LINK_TOKEN_SCRIPT, {
    URLSearchParams,
    location: { pathname, search, hash },
    document: {
      getElementById: (id: string) => ({ token, submit })[id],
    },
    history: {
      replaceState: (_state: null, _title: string, url: string) => {
        shown = url;
      },
    },
  });
  return { token: token.value, buttonWorks: !submit.disabled, shown };
}

describe('the script behind an emailed link', () => {
  it('moves the token from the address into the form, and leaves the language', () => {
    expect(
      openedAt('https://fitadel.example/verify-email?lang=ru#token=t0k3n'),
    ).toEqual({
      token: 't0k3n',
      buttonWorks: true,
      shown: '/verify-email?lang=ru',
    });
  });

  it('changes nothing without a token', () => {
    expect(
      openedAt('https://fitadel.example/verify-email?lang=ru#elsewhere'),
    ).toEqual({
      token: '',
      buttonWorks: false,
      shown: '/verify-email?lang=ru#elsewhere',
    });
  });
});

describe('the button that shows a password', () => {
  /** Runs the script on a stand-in for the page, and does what people and browsers do there */
  function openPage({ autocomplete = 'current-password' } = {}) {
    const window = new EventTarget();
    const field = Object.assign(new EventTarget(), {
      type: 'password',
      autocomplete,
      value: '',
    });
    const attributes: Record<string, string> = { 'aria-pressed': 'false' };
    const button = Object.assign(new EventTarget(), {
      hidden: true,
      setAttribute: (name: string, value: unknown) => {
        attributes[name] = String(value);
      },
    });
    runInNewContext(SHOW_PASSWORD_SCRIPT, {
      document: {
        getElementById: (id: string) =>
          ({ password: field, 'show-password': button })[id],
      },
      addEventListener: window.addEventListener.bind(window),
    });
    return {
      field,
      /** What the field holds now, and how the browser says it came there */
      change(value: string, inputType?: string) {
        field.value = value;
        field.dispatchEvent(Object.assign(new Event('input'), { inputType }));
      },
      press() {
        if (button.hidden) throw new Error('There is no button to press');
        const down = new Event('mousedown', { cancelable: true });
        button.dispatchEvent(down);
        button.dispatchEvent(new Event('click'));
        return { cursorStays: down.defaultPrevented };
      },
      happens: (event: string) => window.dispatchEvent(new Event(event)),
      look: () => ({
        field: field.type,
        button: button.hidden ? 'gone' : attributes['aria-pressed'],
      }),
    };
  }

  const HIDDEN = { field: 'password', button: 'false' };
  const SHOWN = { field: 'text', button: 'true' };
  const NO_BUTTON = { field: 'password', button: 'gone' };

  it('shows what was typed, and lets people go on typing where they were', () => {
    const page = openPage();
    page.change('River', 'insertText');
    expect(page.look()).toEqual(HIDDEN);

    expect(page.press()).toEqual({ cursorStays: true });
    expect(page.look()).toEqual(SHOWN);

    page.change('River cat', 'insertText');
    page.change('River cats', 'insertCompositionText'); // A phone's keyboard
    page.change('River ca', 'deleteContentBackward');
    expect(page.look()).toEqual(SHOWN);
  });

  it('hides it again', () => {
    const page = openPage();
    page.change('River', 'insertText');

    page.press();
    page.press();

    expect(page.look()).toEqual(HIDDEN);
  });

  it('can be pressed before anything is typed', () => {
    const page = openPage();

    page.press();
    page.change('River cat lantern', 'insertFromPaste');

    expect(page.look()).toEqual(SHOWN);
  });

  describe.each([
    { browser: 'Chrome, which says nothing', inputType: undefined },
    { browser: 'Firefox', inputType: 'insertReplacementText' },
  ])('with a saved password, filled in by $browser', ({ inputType }) => {
    it("isn't there, also after changing one letter", () => {
      const page = openPage();
      page.change('saved password', inputType);
      expect(page.look()).toEqual(NO_BUTTON);

      page.change('saved passwordx', 'insertText');
      expect(page.look()).toEqual(NO_BUTTON);

      page.change('saved password', 'deleteContentBackward');
      expect(page.look()).toEqual(NO_BUTTON);
    });

    it('hides what was shown until then', () => {
      const page = openPage();
      page.change('River', 'insertText');
      page.press();

      page.change('saved password', inputType);
      expect(page.look()).toEqual(NO_BUTTON);

      page.change('', 'deleteContentBackward');
      expect(page.look()).toEqual(HIDDEN);
      expect(page.field.autocomplete).toBe('current-password');
    });

    it('is back when the field is empty, for what people type then', () => {
      const page = openPage();
      page.change('saved password', inputType);

      page.change('', 'deleteContentBackward');
      page.change('River', 'insertText');
      page.press();

      expect(page.look()).toEqual(SHOWN);
    });

    it('goes away again when "undo" brings the saved password back', () => {
      const page = openPage();
      page.change('saved password', inputType);
      page.change('', 'deleteContentBackward');
      page.press();

      page.change('saved password', 'historyUndo');

      expect(page.look()).toEqual(NO_BUTTON);
    });
  });

  it.each([
    { event: 'submit', when: 'before the password is sent' },
    { event: 'pagehide', when: 'when people leave the page' },
  ])('hides the password $when', ({ event }) => {
    const page = openPage();
    page.change('River', 'insertText');
    page.press();

    page.happens(event);

    expect(page.look()).toEqual(HIDDEN);
    expect(page.field.autocomplete).toBe('current-password');
  });

  it.each(['current-password', 'new-password'])(
    'tells the browser not to save the page with a %s in it',
    (autocomplete) => {
      const page = openPage({ autocomplete });

      page.press();
      expect(page.field.autocomplete).toBe('off');

      page.press();
      expect(page.field.autocomplete).toBe(autocomplete);
    },
  );

  it('fits on one page with the script behind an emailed link', () => {
    // For a new password both are there, and no name may be declared twice
    expect(
      () => new Script(SHOW_PASSWORD_SCRIPT + LINK_TOKEN_SCRIPT),
    ).not.toThrow();
  });
});
