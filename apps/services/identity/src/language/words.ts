import { createContext, useContext } from 'react';
import { type Words, en } from './en';
import type { Language } from './language';
import { ru } from './ru';

export type { Words };

export const WORDS: Record<Language, Words> = { en, ru };

/** What a page says above its form: a text by its name, or how long to wait */
export type Problem = keyof Words['problems'] | { minutesToWait: number };

/** The language of a page, for everything on it. toHtml sets it: a page can't do without. */
export const LanguageContext = createContext<Language | undefined>(undefined);

export function useLanguage(): Language {
  const language = useContext(LanguageContext);
  if (!language) {
    throw new Error('A page without a language: render it with toHtml');
  }
  return language;
}

export function useWords(): Words {
  return WORDS[useLanguage()];
}
