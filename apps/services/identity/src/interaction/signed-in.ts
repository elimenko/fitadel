import type { InteractionResults } from 'oidc-provider';

/**
 * What the engine gets for a finished sign-in. It's dated with the moment the person sent
 * their password or went to Google, not with the moment the browser goes on, because a
 * sign-in from before a new password doesn't count (signInPolicy).
 */
export function signedIn(accountId: string, at: Date): InteractionResults {
  return { login: { accountId, ts: Math.floor(at.getTime() / 1000) } };
}
