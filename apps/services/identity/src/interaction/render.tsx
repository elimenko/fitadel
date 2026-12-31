import type { Response } from 'express';
import type { ReactElement } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import type { Language } from '../language/language';
import { LanguageContext } from '../language/words';
import { STYLES_HASH } from './styles';

function contentSecurityPolicy(scriptHash?: string) {
  return [
    "default-src 'none'",
    `style-src ${STYLES_HASH}`,
    // Only the files in src/assets
    "font-src 'self'",
    "img-src 'self'",
    // default-src 'none' already blocks scripts; a page may allow its own by hash
    ...(scriptHash ? [`script-src ${scriptHash}`] : []),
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
export function toHtml(
  language: Language,
  page: ReactElement,
  { scriptHash }: { scriptHash?: string } = {},
) {
  return {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Content-Security-Policy': contentSecurityPolicy(scriptHash),
      // Pages carry the interaction id; nothing should keep or forward them
      'Cache-Control': 'no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
    },
    body: `<!doctype html>${renderToStaticMarkup(
      <LanguageContext value={language}>{page}</LanguageContext>,
    )}`,
  };
}

export function renderPage(
  res: Response,
  status: number,
  language: Language,
  page: ReactElement,
  options?: { scriptHash?: string },
) {
  const { headers, body } = toHtml(language, page, options);
  res.status(status).set(headers).send(body);
}
