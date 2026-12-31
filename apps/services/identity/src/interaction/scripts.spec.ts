import { runInNewContext } from 'node:vm';
import { LINK_TOKEN_SCRIPT } from './scripts';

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
