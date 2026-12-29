import type { ReactNode } from 'react';
import { REGISTRATION_LINK_HOURS, RESET_LINK_MINUTES } from '../account/emails';
import { ASSETS_PATH } from './assets';
import {
  EmailField,
  ErrorMessage,
  Field,
  type IconName,
  Layout,
  NewPasswordField,
} from './components';
import { LINK_TOKEN_SCRIPT } from './scripts';

export interface SignInPageProps {
  uid: string;
  /** Kept after a failed attempt, so the user only retypes the password */
  email?: string;
  error?: string;
  /** Offer "Continue with Google" (configured) */
  google?: boolean;
  /** Back from Google with the email of an existing account: sign in to link it */
  linkingGoogle?: boolean;
}

export function SignInPage({
  uid,
  email,
  error,
  google,
  linkingGoogle,
}: SignInPageProps) {
  return (
    <Layout
      title={linkingGoogle ? 'Connect Google' : 'Sign in'}
      cancel={`/interaction/${uid}/abort`}
    >
      {linkingGoogle && (
        <p>
          You already have a Fitadel account with this email. Sign in with your
          password once to connect Google; after that, Continue with Google
          signs you in.
        </p>
      )}
      <ErrorMessage>{error}</ErrorMessage>
      {google && !linkingGoogle && (
        <>
          <form method="post" action={`/interaction/${uid}/google`}>
            <button type="submit" className="google">
              <img src={`${ASSETS_PATH}/google.png`} alt="" width={20} />
              Continue with Google
            </button>
          </form>
          <p className="or">or</p>
        </>
      )}
      <form method="post" action={`/interaction/${uid}/login`}>
        <EmailField email={email} autoFocus={!email} error={error} />
        <Field
          name="password"
          label="Password"
          type="password"
          autoComplete="current-password"
          required
          autoFocus={Boolean(email)}
          error={error}
        />
        <button type="submit">Sign in</button>
      </form>
      <div className="links">
        <a className="action" href={`/interaction/${uid}/forgot`}>
          Forgot your password?
        </a>
        <p>
          New to Fitadel?{' '}
          <a href={`/interaction/${uid}/register`}>Create an account</a>
        </p>
      </div>
    </Layout>
  );
}

export interface RegisterPageProps {
  uid: string;
  /** Kept after a failed attempt; the password never is */
  email?: string;
  displayName?: string;
  error?: string;
}

export function RegisterPage({
  uid,
  email,
  displayName,
  error,
}: RegisterPageProps) {
  return (
    <Layout title="Create an account">
      <ErrorMessage>{error}</ErrorMessage>
      <form method="post" action={`/interaction/${uid}/register`}>
        <EmailField email={email} autoFocus={!email} error={error} />
        <Field
          name="displayName"
          label="Name (optional)"
          autoComplete="name"
          defaultValue={displayName}
        />
        <NewPasswordField
          label="Password"
          autoFocus={Boolean(email)}
          error={error}
        />
        <button type="submit">Create account</button>
      </form>
      <p className="links">
        Already have an account? <a href={`/interaction/${uid}`}>Sign in</a>
      </p>
    </Layout>
  );
}

const CHECK_EMAIL = {
  register: {
    action: 'finish creating your account',
    expires: `${REGISTRATION_LINK_HOURS} hours`,
    done: 'Confirmed your email?',
  },
  reset: {
    action: 'choose a new password',
    expires: `${RESET_LINK_MINUTES} minutes`,
    done: 'Changed your password?',
  },
};

/**
 * After the registration or "forgot password" form, whether the address has an
 * account or not: the same page either way, so it reveals nothing. It stays in the
 * sign-in flow, so signing in afterwards continues to the app.
 */
export function CheckEmailPage({
  uid,
  email,
  purpose,
}: {
  uid: string;
  email: string;
  purpose: keyof typeof CHECK_EMAIL;
}) {
  const text = CHECK_EMAIL[purpose];
  return (
    <Layout title="Check your email" icon="mail">
      <p>
        We sent an email to <strong>{email}</strong>. Open the link in it to{' '}
        {text.action}; it expires in {text.expires}.
      </p>
      <p className="hint">
        Nothing arrived after a few minutes? Check your spam folder, or go back
        and check the address.
      </p>
      <p>
        {text.done} <a href={`/interaction/${uid}`}>Sign in</a>
      </p>
    </Layout>
  );
}

/**
 * A correct password that has appeared in a data breach: the sign-in stops here and a
 * reset link goes to the inbox. Honest about why, so the owner changes it elsewhere too.
 */
export function BreachedPasswordPage({
  uid,
  email,
}: {
  uid: string;
  email: string;
}) {
  return (
    <Layout title="Choose a new password" icon="mail">
      <p>
        Your password is right, but it has appeared in a data breach on another
        site, so attackers try it everywhere. To keep your account safe, we sent
        a link to <strong>{email}</strong> to choose a new one; it expires in{' '}
        {RESET_LINK_MINUTES} minutes.
      </p>
      <p>If you use this password anywhere else, change it there too.</p>
      <p>
        Changed it? <a href={`/interaction/${uid}`}>Sign in</a>
      </p>
    </Layout>
  );
}

export function ForgotPasswordPage({
  uid,
  email,
  error,
}: {
  uid: string;
  email?: string;
  error?: string;
}) {
  return (
    <Layout title="Reset your password">
      <p>We'll email you a link to choose a new password.</p>
      <ErrorMessage>{error}</ErrorMessage>
      <form method="post" action={`/interaction/${uid}/forgot`}>
        <EmailField email={email} autoFocus error={error} />
        <button type="submit">Send link</button>
      </form>
      <p className="links">
        Remembered it? <a href={`/interaction/${uid}`}>Sign in</a>
      </p>
    </Layout>
  );
}

/**
 * The token reaches the form from the link's fragment (see LINK_TOKEN_SCRIPT), or from
 * the server when the form comes back with an error: then it's in this page's body,
 * never in a URL.
 */
function LinkTokenField({ token }: { token?: string }) {
  return <input type="hidden" id="token" name="token" defaultValue={token} />;
}

function LinkTokenScript() {
  return (
    <>
      <noscript>
        <ErrorMessage>
          Turn on JavaScript to continue: it reads the code from the link in
          your browser, so it never travels in a web address.
        </ErrorMessage>
      </noscript>
      <script dangerouslySetInnerHTML={{ __html: LINK_TOKEN_SCRIPT }} />
    </>
  );
}

/**
 * What the emailed link opens. Mail scanners open every link in an email; a page with
 * a button uses nothing up, only the button's POST does. The token stays in the
 * browser (the link's fragment) until then: the script puts it in the form.
 */
export function ConfirmEmailPage() {
  return (
    <Layout title="Confirm your email">
      <p>One last step to create your Fitadel account.</p>
      <form method="post" action="/verify-email">
        <LinkTokenField />
        <button type="submit" id="submit" disabled>
          Confirm email
        </button>
      </form>
      <LinkTokenScript />
    </Layout>
  );
}

/**
 * What the reset link opens. Choosing the password is the deliberate step a scanner
 * won't take, so no separate confirm button is needed.
 */
export function ResetPasswordPage({
  token,
  error,
}: {
  token?: string;
  error?: string;
}) {
  return (
    <Layout title="Choose a new password">
      <ErrorMessage>{error}</ErrorMessage>
      <form method="post" action="/reset-password">
        <LinkTokenField token={token} />
        <NewPasswordField label="New password" autoFocus error={error} />
        <button type="submit" id="submit" disabled={!token}>
          Change password
        </button>
      </form>
      <p className="hint">
        Every device signed in to your account is signed out.
      </p>
      <LinkTokenScript />
    </Layout>
  );
}

/** A page that only tells something */
export function NoticePage(props: {
  title: string;
  icon: IconName;
  children: ReactNode;
}) {
  return <Layout {...props} />;
}

export function ErrorPage({
  message,
  detail,
}: {
  message: string;
  /** For whoever looks into it */
  detail?: string;
}) {
  return (
    <Layout title="Something went wrong" icon="problem">
      <p>{message}</p>
      {detail && <p className="hint">{detail}</p>}
    </Layout>
  );
}

/**
 * The question before a session ends. The form is oidc-provider's, with its token
 * against forged requests; the button belongs to it by id.
 */
export function SignOutPage({ form }: { form: string }) {
  return (
    <Layout title="Sign out?">
      <p>This signs you out in this browser.</p>
      <div>
        <div dangerouslySetInnerHTML={{ __html: form }} />
        <button type="submit" form="op.logoutForm" name="logout" value="yes">
          Sign out
        </button>
      </div>
    </Layout>
  );
}
