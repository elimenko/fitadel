import type { Response } from 'express';
import { createHash } from 'node:crypto';
import { type ReactElement, createContext, useContext } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import type { Language } from '../language/language';
import { LanguageContext } from '../language/words';
import type { PageScript } from './scripts';
import { STYLES_HASH } from './styles';

/** Where the scripts of a page are noted down while toHtml renders it */
const ScriptsContext = createContext<Set<string> | undefined>(undefined);

/**
 * A script of ours on a page. Being here is what allows it in the page's policy; browsers skip
 * any other script and only say so in their console.
 */
export function Script({ code }: { code: PageScript }) {
  const scripts = useContext(ScriptsContext);
  if (!scripts) {
    throw new Error('A script without a policy: render its page with toHtml');
  }
  scripts.add(code);
  return <script dangerouslySetInnerHTML={{ __html: code }} />;
}

const hashOf = (code: string) =>
  `'sha256-${createHash('sha256').update(code).digest('base64')}'`;

function contentSecurityPolicy(scripts: Set<string>) {
  return [
    "default-src 'none'",
    `style-src ${STYLES_HASH}`,
    // Only the files in src/assets
    "font-src 'self'",
    "img-src 'self'",
    // default-src 'none' already blocks scripts; a page allows its own by their hashes
    ...(scripts.size
      ? [`script-src ${[...scripts].map(hashOf).join(' ')}`]
      : []),
    "base-uri 'none'",
    // Nobody may frame the sign-in page (clickjacking)
    "frame-ancestors 'none'",
    // No form-action: Chrome applies it to the redirects after a form post too, and the
    // last redirect goes to the client's redirect_uri on another origin
  ].join('; ');
}

/**
 * A page in a language as HTML, with the headers it needs. React escapes every value, so user
 * input can't add markup.
 */
export function toHtml(language: Language, page: ReactElement) {
  const scripts = new Set<string>();
  // Before the headers: only a rendered page knows its scripts
  const html = renderToStaticMarkup(
    <LanguageContext value={language}>
      <ScriptsContext value={scripts}>{page}</ScriptsContext>
    </LanguageContext>,
  );
  return {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Content-Security-Policy': contentSecurityPolicy(scripts),
      // Pages carry the interaction id; nothing should keep or forward them
      'Cache-Control': 'no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
    },
    body: `<!doctype html>${html}`,
  };
}

export function renderPage(
  res: Response,
  status: number,
  language: Language,
  page: ReactElement,
) {
  const { headers, body } = toHtml(language, page);
  res.status(status).set(headers).send(body);
}
