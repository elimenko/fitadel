import { createHash } from 'node:crypto';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import type { ReactElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import { WORDS } from '../language/words';
import { ASSETS_PATH } from './assets';
import * as pagesModule from './pages';
import {
  BreachedPasswordPage,
  CheckEmailPage,
  ConfirmEmailPage,
  ErrorPage,
  ForgotPasswordPage,
  NoticePage,
  RegisterPage,
  ResetPasswordPage,
  SignInPage,
  SignOutPage,
} from './pages';
import { Script, toHtml } from './render';
import { LINK_TOKEN_SCRIPT, SHOW_PASSWORD_SCRIPT } from './scripts';
import { STYLES, STYLES_HASH } from './styles';

const render = (page: ReactElement) => toHtml('en', page).body;

/** One of each */
const PAGES = [
  <SignInPage uid="u" google error="wrong_password" />,
  <RegisterPage uid="u" />,
  <CheckEmailPage uid="u" email="a@b.c" purpose="reset" />,
  <BreachedPasswordPage uid="u" email="a@b.c" />,
  <ForgotPasswordPage uid="u" />,
  <ConfirmEmailPage />,
  <ResetPasswordPage />,
  <NoticePage icon="done" about="confirmed" />,
  <ErrorPage reason="refused" detail="invalid_client" />,
  <SignOutPage form='<form id="op.logoutForm"></form>' />,
];

describe('every page', () => {
  const pages = PAGES.map((page) => [page.type.name, render(page)] as const);

  // Browsers skip what the policy forbids and only say so in their console
  it.each(pages)('%s has no style attributes', (_, html) => {
    expect(html).not.toMatch(/<[^>]+\sstyle=/);
  });

  it.each(pages)('%s loads only files that are there', (_, html) => {
    const urls = [
      ...html.matchAll(
        /url\(([^)]+)\)|\s(?:src|srcset)="([^"]+)"|<link [^>]*href="([^"]+)"/gi,
      ),
    ].map(([, inStyles, inMarkup, inLink]) => inStyles ?? inMarkup ?? inLink);

    expect(urls).toContain(`${ASSETS_PATH}/manrope.woff2`);
    expect(urls).toContain(`${ASSETS_PATH}/icon.svg`);
    for (const url of urls) {
      expect(url).toMatch(new RegExp(`^${ASSETS_PATH}/[^/]+$`));
      const file = url.slice(ASSETS_PATH.length);
      expect({
        url,
        found: existsSync(join(__dirname, '../assets', file)),
      }).toEqual({ url, found: true });
    }
  });

  it.each(pages)('%s uses only design tokens that exist', (_, html) => {
    const names = (pattern: RegExp) =>
      new Set([...html.matchAll(pattern)].map(([, name]) => name));
    const defined = names(/^\s*(--[\w-]+):/gm);

    expect(defined.size).toBeGreaterThan(0);
    expect(
      [...names(/var\((--[\w-]+)\)/g)].filter((name) => !defined.has(name)),
    ).toEqual([]);
  });

  it.each(PAGES.map((page) => [page.type.name, page] as const))(
    '%s allows its own scripts and no others',
    (_, page) => {
      const { headers, body } = toHtml('en', page);
      const hashes = [
        ...body.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g),
      ].map(
        ([, code]) =>
          `'sha256-${createHash('sha256').update(code).digest('base64')}'`,
      );

      expect(
        /script-src ([^;]*)/.exec(headers['Content-Security-Policy'])?.[1],
      ).toBe(hashes.join(' ') || undefined);
    },
  );

  it("can't have a script that its policy doesn't know about", () => {
    const script = <Script code={LINK_TOKEN_SCRIPT} />;

    expect(() => renderToStaticMarkup(script)).toThrow('without a policy');
  });

  it("can't have a script made from what somebody has typed", () => {
    const email = 'a@b.c';

    // The compiler checks this, not Jest
    // @ts-expect-error Only the scripts in scripts.ts are allowed
    toHtml('en', <Script code={`const email = '${email}';`} />);
  });

  it('forbids everything but its styles, font and pictures', () => {
    expect(
      toHtml('en', <ForgotPasswordPage uid="u" />).headers[
        'Content-Security-Policy'
      ],
    ).toBe(
      `default-src 'none'; style-src ${STYLES_HASH}; font-src 'self'; ` +
        "img-src 'self'; base-uri 'none'; frame-ancestors 'none'",
    );
  });
});

describe('the password field', () => {
  const withPassword = PAGES.map(
    (page) => [page.type.name, page, render(page)] as const,
  ).filter(([, , html]) => html.includes('type="password"'));

  /** The tag with this id; React chooses the order of its attributes */
  const tag = (html: string, id: string) =>
    new RegExp(`<[^>]* id="${id}"[^>]*>`).exec(html)?.[0];

  it('is on three pages', () => {
    expect(withPassword.map(([name]) => name)).toEqual([
      'SignInPage',
      'RegisterPage',
      'ResetPasswordPage',
    ]);
  });

  it.each(withPassword)(
    'has a button on %s, which a screen reader can name',
    (_, page) => {
      for (const language of ['en', 'ru'] as const) {
        const button = tag(toHtml(language, page).body, 'show-password');

        expect(button).toContain(
          `aria-label="${WORDS[language].showPassword}"`,
        );
        expect(button).toContain('aria-pressed="false"');
        // Enter in the field signs in, and doesn't press this one
        expect(button).toContain('type="button"');
      }
    },
  );

  it.each(withPassword)(
    'shows the button on %s only when its script runs',
    (_, _page, html) => {
      const script = html.indexOf(`<script>${SHOW_PASSWORD_SCRIPT}</script>`);

      expect(tag(html, 'show-password')).toContain('hidden=""');
      // It runs at once, and has to find both
      expect(script).toBeGreaterThan(html.indexOf('id="password"'));
      expect(script).toBeGreaterThan(html.indexOf('id="show-password"'));
    },
  );

  it.each(withPassword)(
    'has styles on %s for what the browser does without telling the script',
    (_, _page, html) => {
      // Chrome draws a saved password when the page opens, and when it only offers one
      expect(html).toContain(
        '#password:autofill { -webkit-text-security: disc; }',
      );
      expect(html).toContain('#password:autofill + .show { display: none; }');
      // "+" is the element right after the field
      expect(html).toContain(
        `${tag(html, 'password')}${tag(html, 'show-password')}`,
      );
      // Edge has a button of its own
      expect(html).toContain('#password::-ms-reveal { display: none; }');
    },
  );

  it.each(withPassword)('has nothing corrected on %s', (_, _page, html) => {
    const field = tag(html, 'password');

    expect(field).toContain('autoCapitalize="none"');
    expect(field).toContain('autoCorrect="off"');
    expect(field).toContain('spellCheck="false"');
    expect(field).toContain('writingsuggestions="false"');
  });
});

describe('the language of a page', () => {
  const { problems, notices } = WORDS.en;
  const names = <T extends object>(texts: T) =>
    Object.keys(texts) as (keyof T)[];

  /** One of each, and then every text that only some of them show */
  const everything = [
    ...PAGES,
    <SignInPage uid="u" linkingGoogle error={{ minutesToWait: 5 }} />,
    ...names(problems).map((error) => <SignInPage uid="u" error={error} />),
    <CheckEmailPage uid="u" email="a@b.c" purpose="register" />,
    ...names(notices).map((about) => <NoticePage icon="done" about={about} />),
    <ErrorPage reason="expired" />,
  ].map(
    (page) =>
      [`${page.type.name} ${JSON.stringify(page.props)}`, page] as const,
  );

  /** What people read and screen readers say, except for names and what isn't ours */
  const said = (html: string) =>
    [
      ...html
        .replace(/<(style|script)>[\s\S]*?<\/\1>/g, '')
        .matchAll(/>([^<]+)|\s(?:alt|aria-label|placeholder|title)="([^"]+)"/g),
    ]
      .map(([, text, attribute]) => text ?? attribute)
      .join(' ')
      .replace(/&#?\w+;/g, ' ')
      .replace(/Fitadel|Google|JavaScript|a@b\.c|invalid_client/g, '');

  it.each(everything)('is Russian all over in %s', (_, page) => {
    const html = toHtml('ru', page).body;

    expect(html).toContain('<html lang="ru">');
    expect(said(html).match(/[a-z]+/gi) ?? []).toEqual([]);
  });

  it.each(everything)('is English all over in %s', (_, page) => {
    const html = toHtml('en', page).body;

    expect(html).toContain('<html lang="en">');
    expect(said(html).match(/[а-яё]+/gi) ?? []).toEqual([]);
  });

  it('is checked here for every page there is', () => {
    const checked = new Set<unknown>(everything.map(([, { type }]) => type));

    expect(
      Object.entries(pagesModule)
        .filter(([, page]) => !checked.has(page))
        .map(([name]) => name),
    ).toEqual([]);
  });

  it('has to be there', () => {
    expect(() => renderToStaticMarkup(<ConfirmEmailPage />)).toThrow(
      'without a language',
    );
  });
});

describe('SignInPage', () => {
  it('posts to the interaction it belongs to', () => {
    const html = render(<SignInPage uid="abc123" />);

    expect(html).toContain('action="/interaction/abc123/login"');
    // HTML attribute names are case-insensitive; React keeps the camelCase
    expect(html).toContain('autoComplete="current-password"');
  });

  it('offers Google only when it is configured, as a POST to the interaction', () => {
    const off = render(<SignInPage uid="u" />);
    const on = render(<SignInPage uid="u" google />);

    expect(off).not.toContain('Continue with Google');
    expect(on).toContain('Continue with Google');
    expect(on).toContain('action="/interaction/u/google"');
  });

  it('asks for the password to connect Google, without offering Google again', () => {
    const html = render(
      <SignInPage uid="u" email="bob@gmail.com" google linkingGoogle />,
    );

    expect(html).toContain('Connect Google');
    expect(html).toContain('value="bob@gmail.com"');
    expect(html).not.toContain('action="/interaction/u/google"');
  });

  it('says the error at the field with the cursor, for screen readers', () => {
    const html = render(
      <SignInPage uid="u" email="a@b.c" error="wrong_password" />,
    );
    const described = html.match(/<input[^>]*aria-describedby="error"[^>]*>/g);

    expect(html).toContain('id="error"');
    expect(described).toHaveLength(1);
    expect(described?.[0]).toContain('name="password"');
    expect(described?.[0]).toContain('autofocus=""');
  });

  it('escapes what the user typed, so it cannot become markup', () => {
    const html = render(
      <SignInPage
        uid="u"
        email={'"><script>alert(1)</script>'}
        error="wrong_password"
      />,
    );

    expect(html).not.toContain('<script>alert');
    expect(html).toContain('&quot;&gt;&lt;script&gt;alert');
    expect(html).toContain('role="alert"');
  });

  it('includes exactly the stylesheet the Content Security Policy allows', () => {
    const html = render(<SignInPage uid="u" />);
    const style = /<style>([\s\S]*?)<\/style>/.exec(html)?.[1];

    expect(style).toBe(STYLES);
    expect(STYLES_HASH).toBe(
      `'sha256-${createHash('sha256')
        .update(style ?? '')
        .digest('base64')}'`,
    );
  });
});

describe('registration pages', () => {
  it('keeps "check your email" inside the sign-in flow', () => {
    const html = render(
      <CheckEmailPage uid="abc123" email="a@b.c" purpose="register" />,
    );

    expect(html).toContain('href="/interaction/abc123"');
    expect(html).toContain('<strong>a@b.c</strong>');
  });

  it('confirms with a POST, so opening the link uses nothing up', () => {
    const html = render(<ConfirmEmailPage />);

    expect(html).toContain('action="/verify-email?lang=en" method="post"');
    // Filled in the browser from the link's fragment; the server never had it
    expect(html).toContain('<input type="hidden" id="token" name="token"/>');
    expect(html).toMatch(/<button[^>]*disabled/);
  });

  it('has the script that gets the token from the link', () => {
    expect(render(<ConfirmEmailPage />)).toContain(
      `<script>${LINK_TOKEN_SCRIPT}</script>`,
    );
  });
});

describe('password reset pages', () => {
  it('offers a reset from the sign-in page, inside the flow', () => {
    const html = render(<SignInPage uid="abc123" />);

    expect(html).toContain('href="/interaction/abc123/forgot"');
  });

  it('waits for the script before the token is there', () => {
    const html = render(<ResetPasswordPage />);

    expect(html).toContain('action="/reset-password?lang=en" method="post"');
    expect(html).toContain('<input type="hidden" id="token" name="token"/>');
    expect(html).toMatch(/<button[^>]*disabled/);
    expect(html).toContain('autoComplete="new-password"');
    expect(html).toContain(`<script>${LINK_TOKEN_SCRIPT}</script>`);
  });

  it('keeps the token in the page body after a rejected password', () => {
    const html = render(<ResetPasswordPage token="t0k3n" error="too_short" />);

    expect(html).toContain('name="token" value="t0k3n"');
    expect(html).not.toMatch(/<button[^>]*disabled/);
    expect(html).toContain('role="alert"');
  });
});
