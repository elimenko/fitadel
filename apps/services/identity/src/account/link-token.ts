import { createHash, randomBytes } from 'node:crypto';

export const REGISTRATION_LINK_HOURS = 24;
/** Shorter: whoever has this link can take over the account */
export const RESET_LINK_MINUTES = 30;

/**
 * Tokens for emailed links (registration, password reset): 32 random bytes, so they
 * can't be guessed. Links carry the token; the database only its hash, so a leaked
 * table opens nothing.
 */
export function newLinkToken(): {
  token: string;
  hash: Uint8Array<ArrayBuffer>;
} {
  const token = randomBytes(32).toString('base64url');
  return { token, hash: linkTokenHash(token) };
}

export function linkTokenHash(token: string): Uint8Array<ArrayBuffer> {
  return new Uint8Array(createHash('sha256').update(token).digest());
}
