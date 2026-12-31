import { languageFor } from './language';

/** A browser with these languages, the favourite one first */
const browser = (...languages: string[]) => ({
  acceptsLanguages: () => languages,
});

describe('languageFor', () => {
  it('takes what the app or the link asks for, whatever the browser speaks', () => {
    expect(languageFor(browser('en'), 'ru')).toBe('ru');
    expect(languageFor(browser('ru'), 'en')).toBe('en');
  });

  it('takes the first language that it speaks', () => {
    expect(languageFor(browser('en'), 'pl ru en')).toBe('ru');
    expect(languageFor(browser('pl', 'ru', 'en'))).toBe('ru');
  });

  it('goes by the first part of a tag', () => {
    expect(languageFor(browser('en'), 'ru-BY')).toBe('ru');
    expect(languageFor(browser('RU-ru', 'en'))).toBe('ru');
    expect(languageFor(browser('en'), 'rue')).toBe('en');
  });

  it.each([undefined, '', 'pl'])(
    "goes on with the browser's languages when asked for %p",
    (asked) => {
      expect(languageFor(browser('ru'), asked)).toBe('ru');
    },
  );

  it('speaks English with everyone else', () => {
    expect(languageFor(browser('pl', 'de'))).toBe('en');
    // No header at all; a header that names no language
    expect(languageFor(browser('*'))).toBe('en');
    expect(languageFor(browser())).toBe('en');
  });

  it.each([
    { what: 'sent twice', asked: ['ru', 'ru'] },
    { what: 'nested', asked: { ru: 'ru' } },
    { what: 'too long', asked: `${'pl '.repeat(50)}ru` },
  ])('ignores a language that is $what', ({ asked }) => {
    expect(languageFor(browser('en'), asked)).toBe('en');
  });
});
