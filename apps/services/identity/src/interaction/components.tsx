import type { ComponentProps, ReactNode } from 'react';
import { PASSWORD_MIN_LENGTH } from '../account/password-policy';
import { BAR_COLORS } from '../generated/design-tokens';
import { type Problem, useLanguage, useWords } from '../language/words';
import { ASSETS_PATH } from './assets';
import { Logo } from './logo';
import { Script } from './render';
import { SHOW_PASSWORD_SCRIPT } from './scripts';
import { STYLES } from './styles';

/** Every page: the header, the title, and what the page is about below it */
export function Layout({
  title,
  icon,
  cancel,
  children,
}: {
  title: string;
  /** On a page that only tells something: what kind of news it is */
  icon?: IconName;
  /** Where "Cancel" leads, on a page with something to cancel */
  cancel?: string;
  children?: ReactNode;
}) {
  const words = useWords();
  return (
    <html lang={useLanguage()}>
      <head>
        <meta charSet="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        {(['light', 'dark'] as const).map((scheme) => (
          <meta
            key={scheme}
            name="theme-color"
            media={`(prefers-color-scheme: ${scheme})`}
            content={BAR_COLORS[scheme]}
          />
        ))}
        <title>{`${title} · Fitadel`}</title>
        <link
          rel="icon"
          type="image/svg+xml"
          href={`${ASSETS_PATH}/icon.svg`}
        />
        {/* Our own constant, allowed by its hash in the Content Security Policy */}
        <style dangerouslySetInnerHTML={{ __html: STYLES }} />
      </head>
      <body>
        <header>
          <Logo />
          Fitadel
          {cancel && (
            <a className="action" href={cancel}>
              {words.cancel}
            </a>
          )}
        </header>
        <main>
          {icon && (
            <span className="badge">
              <Icon name={icon} />
            </span>
          )}
          <h1>{title}</h1>
          {children}
        </main>
      </body>
    </html>
  );
}

/** Drawn like the icons of the app (AppIcons), in a box of 24 by 24 */
const ICONS = {
  mail: 'M4.8 5.6h14.4a1.8 1.8 0 0 1 1.8 1.8v9.2a1.8 1.8 0 0 1-1.8 1.8H4.8A1.8 1.8 0 0 1 3 16.6V7.4a1.8 1.8 0 0 1 1.8-1.8zM3.6 6.8l8.4 6.4 8.4-6.4',
  done: 'M4.8 12.6l4.8 4.8 9.6-10.8',
  problem:
    'M3.3 12a8.7 8.7 0 1 0 17.4 0a8.7 8.7 0 1 0-17.4 0M12 7.6v5.2M12 16.3v.01',
  eye: 'M2.6 12C4.9 8 8.1 5.9 12 5.9s7.1 2.1 9.4 6.1c-2.3 4-5.5 6.1-9.4 6.1S4.9 16 2.6 12zM9.1 12a2.9 2.9 0 1 0 5.8 0a2.9 2.9 0 1 0-5.8 0',
};

export type IconName = keyof typeof ICONS;

function Icon({ name, children }: { name: IconName; children?: ReactNode }) {
  return (
    <svg className="icon" viewBox="0 0 24 24" aria-hidden="true">
      <path d={ICONS[name]} />
      {children}
    </svg>
  );
}

const ERROR_ID = 'error';

export function ErrorMessage({ error }: { error?: Problem }) {
  const { problems, tooManyAttempts } = useWords();
  return (
    error && (
      <div id={ERROR_ID} className="error" role="alert">
        <Icon name="problem" />
        {typeof error === 'string'
          ? problems[error]
          : tooManyAttempts(error.minutesToWait)}
      </div>
    )
  );
}

export function Field({
  name,
  label,
  hint,
  error,
  autoFocus,
  children,
  ...input
}: {
  name: string;
  label: string;
  hint?: string;
  /**
   * What the page's error message is about. Screen readers start at the field with the
   * cursor, so that field refers to the message: otherwise a page that comes back seems
   * unchanged.
   */
  error?: Problem;
  /** Stands in the field, at its end */
  children?: ReactNode;
} & ComponentProps<'input'>) {
  const hintId = `${name}-hint`;
  const describedBy = [autoFocus && error && ERROR_ID, hint && hintId]
    .filter(Boolean)
    .join(' ');
  return (
    <div className="field">
      <label htmlFor={name}>{label}</label>
      <input
        id={name}
        name={name}
        autoFocus={autoFocus}
        aria-describedby={describedBy || undefined}
        {...input}
      />
      {children}
      {hint && (
        <p id={hintId} className="hint">
          {hint}
        </p>
      )}
    </div>
  );
}

export function EmailField({
  email,
  ...field
}: {
  email?: string;
  autoFocus: boolean;
  error?: Problem;
}) {
  return (
    <Field
      name="email"
      label={useWords().email}
      type="email"
      autoComplete="username"
      defaultValue={email}
      required
      {...field}
    />
  );
}

/**
 * A password, with a button that shows what was typed. There is one to a page: the script finds
 * both by their ids.
 */
export function PasswordField(
  field: Omit<ComponentProps<typeof Field>, 'name' | 'children'>,
) {
  return (
    <>
      <Field
        name="password"
        type="password"
        required
        // Nothing corrects a password or goes on with it, also while it's shown, and no spelling
        // check gets it
        autoCapitalize="none"
        autoCorrect="off"
        spellCheck={false}
        // React's types don't know this one yet
        {...{ writingsuggestions: 'false' }}
        {...field}
      >
        <button
          type="button"
          id="show-password"
          className="show"
          aria-label={useWords().showPassword}
          aria-pressed="false"
          // Until the script runs: without it, the button would do nothing
          hidden
        >
          <Icon name="eye">
            {/* Crosses the eye out while the password is shown */}
            <path className="strike" d="M4.6 4.6l14.8 14.8" />
          </Icon>
        </button>
      </Field>
      <Script code={SHOW_PASSWORD_SCRIPT} />
    </>
  );
}

export function NewPasswordField(field: {
  label: string;
  autoFocus: boolean;
  error?: Problem;
}) {
  return (
    // No maxLength: it would silently cut a pasted password; the server checks
    <PasswordField
      hint={useWords().newPasswordHint}
      autoComplete="new-password"
      minLength={PASSWORD_MIN_LENGTH}
      {...field}
    />
  );
}
