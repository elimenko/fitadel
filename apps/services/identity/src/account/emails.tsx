import type { ReactNode } from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import type { EmailMessage } from '../email/mailer';
import type { Language } from '../language/language';
import { WORDS, type Words } from '../language/words';

/**
 * The emails identity sends, in the language of the page on which they were asked for. Each is
 * plain text and HTML. Email clients ignore most CSS and run no scripts, so the HTML is plain
 * markup; React escapes every value.
 */

type EmailWords = Words['emails'];

export function verificationEmail(
  language: Language,
  input: { to: string; displayName?: string; link: string },
): EmailMessage {
  return withLink(language, WORDS[language].emails.verification, input);
}

/**
 * Sent instead of a verification email when the address already has an account, so
 * the registration page looks the same either way and reveals nothing.
 */
export function alreadyRegisteredEmail(
  language: Language,
  input: { to: string },
): EmailMessage {
  return withoutLink(language, WORDS[language].emails.alreadyRegistered, input);
}

export function passwordResetEmail(
  language: Language,
  input: { to: string; link: string },
): EmailMessage {
  return withLink(language, WORDS[language].emails.passwordReset, input);
}

/**
 * Sent instead of a reset link when the address has no account, so the "forgot
 * password" page looks the same and does the same work either way.
 */
export function noAccountEmail(
  language: Language,
  input: { to: string },
): EmailMessage {
  return withoutLink(language, WORDS[language].emails.noAccount, input);
}

/** After a reset: if it wasn't the owner, this is how they find out */
export function passwordChangedEmail(
  language: Language,
  input: { to: string },
): EmailMessage {
  return withoutLink(language, WORDS[language].emails.passwordChanged, input);
}

function withLink(
  language: Language,
  words: EmailWords['verification' | 'passwordReset'],
  { to, displayName, link }: { to: string; displayName?: string; link: string },
): EmailMessage {
  const greeting = WORDS[language].emails.greeting(displayName);
  const { subject, intro, introAsText, action, expires, ignore } = words;
  return {
    to,
    subject,
    text: [greeting, introAsText, link, expires, ignore].join('\n\n'),
    html: html(
      language,
      <>
        <p>{greeting}</p>
        <p>{intro}</p>
        <p>
          <a href={link}>{action}</a>
        </p>
        <p>{expires}</p>
        <p>{ignore}</p>
      </>,
    ),
  };
}

function withoutLink(
  language: Language,
  words: EmailWords['alreadyRegistered' | 'noAccount' | 'passwordChanged'],
  { to }: { to: string },
): EmailMessage {
  const { subject, happened, ifYou, ifNotYou } = words;
  const greeting = WORDS[language].emails.greeting();
  const paragraphs = [greeting, happened, ifYou, ifNotYou];
  return {
    to,
    subject,
    text: paragraphs.join('\n\n'),
    html: html(
      language,
      paragraphs.map((paragraph) => <p key={paragraph}>{paragraph}</p>),
    ),
  };
}

function html(language: Language, children: ReactNode): string {
  return `<!doctype html>${renderToStaticMarkup(
    <html lang={language}>
      <body style={{ fontFamily: 'system-ui, sans-serif', lineHeight: 1.5 }}>
        {children}
      </body>
    </html>,
  )}`;
}
