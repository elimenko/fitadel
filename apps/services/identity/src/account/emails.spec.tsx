import { LANGUAGES, type Language } from '../language/language';
import {
  alreadyRegisteredEmail,
  noAccountEmail,
  passwordChangedEmail,
  passwordResetEmail,
  verificationEmail,
} from './emails';

const to = 'a@b.c';
const link = 'http://localhost:3010/verify-email?lang=ru#token=abc';

/** One of each */
const emailsIn = (language: Language) => ({
  verification: verificationEmail(language, { to, link }),
  alreadyRegistered: alreadyRegisteredEmail(language, { to }),
  passwordReset: passwordResetEmail(language, { to, link }),
  noAccount: noAccountEmail(language, { to }),
  passwordChanged: passwordChangedEmail(language, { to }),
});

describe.each([
  { language: 'en', others: /[а-яё]+/gi },
  { language: 'ru', others: /[a-z]+/gi },
] as const)('every email in $language', ({ language, others }) => {
  it.each(Object.entries(emailsIn(language)))(
    'is in that language all over: %s',
    (_, { subject, text, html = '' }) => {
      const read = html.replace(/<[^>]*>/g, ' ').replace(/&#?\w+;/g, ' ');
      const words = [subject, text, read].join(' ');

      expect(html).toContain(`<html lang="${language}">`);
      expect(
        words.replaceAll(link, '').replaceAll('Fitadel', '').match(others),
      ).toBeNull();
    },
  );
});

describe.each(LANGUAGES)('the emails in %s', (language) => {
  const emails = emailsIn(language);

  it.each([emails.verification, emails.passwordReset])(
    'carry their link in the text and in the HTML: $subject',
    (email) => {
      expect(email.to).toBe(to);
      expect(email.text).toContain(`\n${link}\n`);
      expect(email.html).toContain(`href="${link}"`);
    },
  );

  it.each([emails.alreadyRegistered, emails.noAccount, emails.passwordChanged])(
    'have no link when there is nothing to finish: $subject',
    (email) => {
      expect(email.to).toBe(to);
      expect(email.text).not.toContain('http');
      expect(email.html).not.toContain('href');
    },
  );

  it('escape the name that somebody typed', () => {
    const { html } = verificationEmail(language, {
      to,
      displayName: '<img src=x onerror=alert(1)>',
      link,
    });

    expect(html).not.toContain('<img');
    expect(html).toContain('&lt;img');
  });
});

it('greets people by their name when they gave one', () => {
  const greeting = (language: Language, displayName?: string) =>
    verificationEmail(language, { to, displayName, link }).text.split('\n')[0];

  expect([greeting('en', 'Anna'), greeting('en')]).toEqual(['Hi Anna,', 'Hi,']);
  expect([greeting('ru', 'Anna'), greeting('ru')]).toEqual([
    'Здравствуйте, Anna!',
    'Здравствуйте!',
  ]);
});

it('says how long the links work', () => {
  const [en, ru] = [emailsIn('en'), emailsIn('ru')];

  expect(en.verification.text).toContain('expires in 24 hours.');
  expect(ru.verification.text).toContain('действует 24 часа.');
  expect(en.passwordReset.text).toContain('expires in 30 minutes.');
  expect(ru.passwordReset.text).toContain('действует 30 минут.');
});
