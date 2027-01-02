import type { ReactNode } from 'react';
import {
  REGISTRATION_LINK_HOURS,
  RESET_LINK_MINUTES,
} from '../account/link-token';
import {
  PASSWORD_MAX_LENGTH,
  PASSWORD_MIN_LENGTH,
} from '../account/password-policy';
import { timeIn } from './time';

const { hours, minutes, inMinutes } = timeIn('en');

/**
 * Everything the pages and the emails say, in English. The names say where a text stands, not
 * what it says: one "Sign in" is three different texts in Russian. Where an address stands in
 * a sentence, the page hands it over, because the page makes it bold.
 */
export const en = {
  cancel: 'Cancel',
  email: 'Email',
  password: 'Password',
  /** The button with the eye. Screen readers say by themselves whether it's on */
  showPassword: 'Show password',
  newPasswordHint: `At least ${PASSWORD_MIN_LENGTH} characters. A few unrelated words are easy to remember and hard to guess.`,
  /** The link to the sign-in page after a question, such as "Remembered it?" */
  signInLink: 'Sign in',

  signIn: {
    title: 'Sign in',
    // Google's own words for its button, in every language
    google: 'Continue with Google',
    or: 'or',
    button: 'Sign in',
    forgot: 'Forgot your password?',
    newHere: 'New to Fitadel?',
    register: 'Create an account',
  },
  connectGoogle: {
    title: 'Connect Google',
    text: 'You already have a Fitadel account with this email. Sign in with your password once to connect Google; after that, Continue with Google signs you in.',
  },
  register: {
    title: 'Create an account',
    name: 'Name (optional)',
    button: 'Create account',
    haveAccount: 'Already have an account?',
  },
  checkEmail: {
    title: 'Check your email',
    register: {
      text: (email: ReactNode) => (
        <>
          We sent an email to {email}. Open the link in it to finish creating
          your account; it expires in {hours(REGISTRATION_LINK_HOURS)}.
        </>
      ),
      done: 'Confirmed your email?',
    },
    reset: {
      text: (email: ReactNode) => (
        <>
          We sent an email to {email}. Open the link in it to choose a new
          password; it expires in {minutes(RESET_LINK_MINUTES)}.
        </>
      ),
      done: 'Changed your password?',
    },
    hint: 'Nothing arrived after a few minutes? Check your spam folder, or go back and check the address.',
  },
  confirmEmail: {
    title: 'Confirm your email',
    text: 'One last step to create your Fitadel account.',
    button: 'Confirm email',
  },
  forgot: {
    title: 'Reset your password',
    text: "We'll email you a link to choose a new password.",
    button: 'Send link',
    remembered: 'Remembered it?',
  },
  newPassword: {
    title: 'Choose a new password',
    label: 'New password',
    button: 'Change password',
    hint: 'Every device signed in to your account is signed out.',
  },
  breached: {
    text: (email: ReactNode) => (
      <>
        Your password is right, but it has appeared in a data breach on another
        site, so attackers try it everywhere. To keep your account safe, we sent
        a link to {email} to choose a new one; it expires in{' '}
        {minutes(RESET_LINK_MINUTES)}.
      </>
    ),
    elsewhere: 'If you use this password anywhere else, change it there too.',
    done: 'Changed it?',
  },
  signOut: {
    title: 'Sign out?',
    text: 'This signs you out in this browser.',
    button: 'Sign out',
  },

  /** Pages that only tell something, named after what happened */
  notices: {
    confirmed: {
      title: 'Email confirmed',
      text: 'Your Fitadel account is ready. Go back to the page where you registered and sign in, or sign in from the app.',
    },
    already_registered: {
      title: 'You already have an account',
      text: 'This email already has a Fitadel account. Go back to the page where you registered and sign in, or sign in from the app.',
    },
    registration_link_expired: {
      title: "This link doesn't work anymore",
      text: "It has expired or was already used. If your account isn't ready yet, register again to get a new link.",
    },
    reset_link_expired: {
      title: "This link doesn't work anymore",
      text: 'It has expired or was already used. Ask for a new one with "Forgot your password?" on the sign-in page.',
    },
    password_changed: {
      title: 'Password changed',
      text: 'Every device was signed out. Go back to the sign-in page, or open the app, and sign in with your new password.',
    },
    signed_out: {
      title: "You're signed out",
      text: 'You can close this page.',
    },
  },
  error: {
    title: 'Something went wrong',
    expired:
      'This sign-in has expired or was opened in another browser. Go back to the app and start again.',
    refused: 'Go back to the app and try again.',
  },

  /** What stands above a form when something is wrong */
  problems: {
    sign_in_incomplete: 'Enter your email and password.',
    wrong_password: "That email and password don't match.",
    google_unverified:
      "Google hasn't confirmed that email address, so it can't sign you in. Use your email and password instead.",
    google_failed:
      "Signing in with Google didn't work. Try again, or use your email and password.",
    registration_incomplete: 'Enter a valid email and a password.',
    invalid_email: 'Enter a valid email.',
    too_short: `Use at least ${PASSWORD_MIN_LENGTH} characters.`,
    too_long: `Use at most ${PASSWORD_MAX_LENGTH} characters.`,
    breached:
      'This password has appeared in a data breach, so attackers try it first. Choose another one.',
    no_javascript:
      'Turn on JavaScript to continue: it reads the code from the link in your browser, so it never travels in a web address.',
  },
  tooManyAttempts: (minutesToWait: number) =>
    `Too many attempts. Try again ${inMinutes(minutesToWait)}.`,

  emails: {
    greeting: (name?: string) => (name ? `Hi ${name},` : 'Hi,'),
    verification: {
      subject: 'Confirm your email for Fitadel',
      intro: 'Confirm your email to finish creating your Fitadel account:',
      /** In the plain text, where the link itself follows, not its name */
      introAsText:
        'Open this link to confirm your email and finish creating your Fitadel account:',
      action: 'Confirm email',
      expires: `The link works once and expires in ${hours(REGISTRATION_LINK_HOURS)}.`,
      ignore:
        "If you didn't create a Fitadel account, ignore this email: no account is created without the link.",
    },
    alreadyRegistered: {
      subject: 'You already have a Fitadel account',
      happened:
        'Someone, hopefully you, tried to create a Fitadel account with this email address. It already has an account, so nothing changed.',
      ifYou: 'If it was you, sign in from the app with your password.',
      ifNotYou:
        "If it wasn't you, you can ignore this email. Your account is safe.",
    },
    passwordReset: {
      subject: 'Reset your Fitadel password',
      intro: 'Choose a new password for your Fitadel account:',
      introAsText:
        'Open this link to choose a new password for your Fitadel account:',
      action: 'Reset password',
      expires: `The link works once and expires in ${minutes(RESET_LINK_MINUTES)}.`,
      ignore:
        "If you didn't ask for this, ignore this email: your password stays as it is.",
    },
    noAccount: {
      subject: 'No Fitadel account for this address',
      happened:
        'Someone, hopefully you, asked to reset the Fitadel password for this email address, but there is no Fitadel account for it.',
      ifYou:
        'If it was you, you may have registered with another address, or you can create an account from the app.',
      ifNotYou: "If it wasn't you, you can ignore this email.",
    },
    passwordChanged: {
      subject: 'Your Fitadel password was changed',
      happened:
        'The password for your Fitadel account was just changed, and every device was signed out.',
      ifYou: "If it was you, there's nothing to do.",
      ifNotYou:
        "If it wasn't you, someone can read your email: secure your email account first, then reset your Fitadel password from the sign-in page.",
    },
  },
};

/** What every language has to say: a text that is missing or left over doesn't compile */
export type Words = typeof en;
