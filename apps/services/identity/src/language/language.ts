import { z } from 'zod';

/** The languages of the pages and the emails */
export const LANGUAGES = ['en', 'ru'] as const;
export type Language = (typeof LANGUAGES)[number];

/**
 * What an app or an emailed link asks for: tags with spaces between them, the best one first
 * (`ui_locales` in OpenID Connect). It comes from outside, so anything else counts as nothing.
 */
const askedFor = z
  .string()
  .max(100)
  .transform((tags) => tags.split(' '))
  .catch([]);

/**
 * The language of a page: the first one we speak of those that the app or the link asks for,
 * then of the browser's, and English when there is none. Only the first part of a tag counts,
 * as in the app: `ru-BY` is Russian.
 */
export function languageFor(
  browser: { acceptsLanguages(): string[] },
  asked?: unknown,
): Language {
  const wanted = [...askedFor.parse(asked), ...browser.acceptsLanguages()];
  for (const tag of wanted) {
    const [language] = tag.toLowerCase().split('-');
    const spoken = LANGUAGES.find((ours) => ours === language);
    if (spoken) return spoken;
  }
  return 'en';
}
