import {
  type Problem,
  type Words,
  useLanguage,
  useWords,
} from '../language/words';
import { ASSETS_PATH } from './assets';
import {
  EmailField,
  ErrorMessage,
  Field,
  type IconName,
  Layout,
  NewPasswordField,
} from './components';
import { Script } from './render';
import { LINK_TOKEN_SCRIPT } from './scripts';

export interface SignInPageProps {
  uid: string;
  /** Kept after a failed attempt, so the user only retypes the password */
  email?: string;
  error?: Problem;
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
  const { signIn, connectGoogle, password } = useWords();
  return (
    <Layout
      title={linkingGoogle ? connectGoogle.title : signIn.title}
      cancel={`/interaction/${uid}/abort`}
    >
      {linkingGoogle && <p>{connectGoogle.text}</p>}
      <ErrorMessage error={error} />
      {google && !linkingGoogle && (
        <>
          <form method="post" action={`/interaction/${uid}/google`}>
            <button type="submit" className="google">
              <img src={`${ASSETS_PATH}/google.png`} alt="" width={20} />
              {signIn.google}
            </button>
          </form>
          <p className="or">{signIn.or}</p>
        </>
      )}
      <form method="post" action={`/interaction/${uid}/login`}>
        <EmailField email={email} autoFocus={!email} error={error} />
        <Field
          name="password"
          label={password}
          type="password"
          autoComplete="current-password"
          required
          autoFocus={Boolean(email)}
          error={error}
        />
        <button type="submit">{signIn.button}</button>
      </form>
      <div className="links">
        <a className="action" href={`/interaction/${uid}/forgot`}>
          {signIn.forgot}
        </a>
        <p>
          {signIn.newHere}{' '}
          <a href={`/interaction/${uid}/register`}>{signIn.register}</a>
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
  error?: Problem;
}

export function RegisterPage({
  uid,
  email,
  displayName,
  error,
}: RegisterPageProps) {
  const { register, password, signInLink } = useWords();
  return (
    <Layout title={register.title}>
      <ErrorMessage error={error} />
      <form method="post" action={`/interaction/${uid}/register`}>
        <EmailField email={email} autoFocus={!email} error={error} />
        <Field
          name="displayName"
          label={register.name}
          autoComplete="name"
          defaultValue={displayName}
        />
        <NewPasswordField
          label={password}
          autoFocus={Boolean(email)}
          error={error}
        />
        <button type="submit">{register.button}</button>
      </form>
      <p className="links">
        {register.haveAccount} <a href={`/interaction/${uid}`}>{signInLink}</a>
      </p>
    </Layout>
  );
}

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
  purpose: 'register' | 'reset';
}) {
  const { checkEmail, signInLink } = useWords();
  const { text, done } = checkEmail[purpose];
  return (
    <Layout title={checkEmail.title} icon="mail">
      <p>{text(<strong>{email}</strong>)}</p>
      <p className="hint">{checkEmail.hint}</p>
      <p>
        {done} <a href={`/interaction/${uid}`}>{signInLink}</a>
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
  const { newPassword, breached, signInLink } = useWords();
  return (
    <Layout title={newPassword.title} icon="mail">
      <p>{breached.text(<strong>{email}</strong>)}</p>
      <p>{breached.elsewhere}</p>
      <p>
        {breached.done} <a href={`/interaction/${uid}`}>{signInLink}</a>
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
  error?: Problem;
}) {
  const { forgot, signInLink } = useWords();
  return (
    <Layout title={forgot.title}>
      <p>{forgot.text}</p>
      <ErrorMessage error={error} />
      <form method="post" action={`/interaction/${uid}/forgot`}>
        <EmailField email={email} autoFocus error={error} />
        <button type="submit">{forgot.button}</button>
      </form>
      <p className="links">
        {forgot.remembered} <a href={`/interaction/${uid}`}>{signInLink}</a>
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
        <ErrorMessage error="no_javascript" />
      </noscript>
      <Script code={LINK_TOKEN_SCRIPT} />
    </>
  );
}

/**
 * What the emailed link opens. Mail scanners open every link in an email; a page with
 * a button uses nothing up, only the button's POST does. The token stays in the
 * browser (the link's fragment) until then: the script puts it in the form.
 */
export function ConfirmEmailPage() {
  const { confirmEmail } = useWords();
  return (
    <Layout title={confirmEmail.title}>
      <p>{confirmEmail.text}</p>
      <form method="post" action={`/verify-email?lang=${useLanguage()}`}>
        <LinkTokenField />
        <button type="submit" id="submit" disabled>
          {confirmEmail.button}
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
  error?: Problem;
}) {
  const { newPassword } = useWords();
  return (
    <Layout title={newPassword.title}>
      <ErrorMessage error={error} />
      <form method="post" action={`/reset-password?lang=${useLanguage()}`}>
        <LinkTokenField token={token} />
        <NewPasswordField label={newPassword.label} autoFocus error={error} />
        <button type="submit" id="submit" disabled={!token}>
          {newPassword.button}
        </button>
      </form>
      <p className="hint">{newPassword.hint}</p>
      <LinkTokenScript />
    </Layout>
  );
}

/** A page that only tells something */
export function NoticePage({
  icon,
  about,
}: {
  icon: IconName;
  about: keyof Words['notices'];
}) {
  const { title, text } = useWords().notices[about];
  return (
    <Layout title={title} icon={icon}>
      <p>{text}</p>
    </Layout>
  );
}

/** The end of a sign-in that can't go on; the app has to start again */
export function ErrorPage({
  reason,
  detail,
}: {
  reason: 'expired' | 'refused';
  /** For whoever looks into it, in English */
  detail?: string;
}) {
  const { error } = useWords();
  return (
    <Layout title={error.title} icon="problem">
      <p>{error[reason]}</p>
      {detail && (
        <p className="hint" lang="en">
          {detail}
        </p>
      )}
    </Layout>
  );
}

/**
 * The question before a session ends. The form is oidc-provider's, with its token
 * against forged requests; the button belongs to it by id.
 */
export function SignOutPage({ form }: { form: string }) {
  const { signOut } = useWords();
  return (
    <Layout title={signOut.title}>
      <p>{signOut.text}</p>
      <div>
        <div dangerouslySetInnerHTML={{ __html: form }} />
        <button type="submit" form="op.logoutForm" name="logout" value="yes">
          {signOut.button}
        </button>
      </div>
    </Layout>
  );
}
