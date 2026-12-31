import type { LoggerService } from '@nestjs/common';
import type { EventEmitter } from 'node:events';
import Provider, {
  type Account,
  type ClientMetadata,
  type Configuration,
  type KoaContextWithOIDC,
  errors,
  interactionPolicy,
} from 'oidc-provider';
import type { Env } from '../config/env';
import type { PrismaClient } from '../generated/prisma/client';
import { oidcPayloadAdapterFactory } from './oidc-payload-adapter';
import { providerPages } from './provider-pages';

/** The scope that grants access to Fitadel's API; first-party clients request it. */
export const API_SCOPE = 'api';

const ACCESS_TOKEN_TTL = 10 * 60;
const DAY = 24 * 60 * 60;

/** What runs on a person's own device can't keep a secret, so it has none (RFC 8252) */
const PUBLIC_CLIENT = {
  application_type: 'native',
  token_endpoint_auth_method: 'none',
  grant_types: ['authorization_code', 'refresh_token'],
  response_types: ['code'],
  id_token_signed_response_alg: 'ES256',
} satisfies Partial<ClientMetadata>;

/** The Android app; the browser hands its answer to a private address (ADR-0018) */
const APP_CLIENT: ClientMetadata = {
  ...PUBLIC_CLIENT,
  client_id: 'fitadel-android',
  redirect_uris: ['app.fitadel:/signed-in'],
};

/**
 * Local tools and manual testing (tools/fitadel-dev), on a loopback redirect whose port
 * varies per run
 */
const DEV_CLIENT: ClientMetadata = {
  ...PUBLIC_CLIENT,
  client_id: 'fitadel-dev',
  redirect_uris: ['http://127.0.0.1/'],
};

/** A lifetime in days: people stay signed in to the app for longer than elsewhere */
const daysFor =
  (days: { app: number; others: number }) =>
  (_ctx: KoaContextWithOIDC, { clientId }: { clientId?: string }) =>
    (clientId === APP_CLIENT.client_id ? days.app : days.others) * DAY;

/** When to ask for a sign-in: the engine's rules and two of ours */
function signInPolicy(prisma: PrismaClient) {
  const { Check, base } = interactionPolicy;
  const policy = base();
  const askIf = (
    reason: string,
    isNeeded: (oidc: KoaContextWithOIDC['oidc']) => boolean | Promise<boolean>,
  ) =>
    policy
      .get('login')
      ?.checks.add(
        new Check(reason, 'a sign-in is required', async ({ oidc }) =>
          (await isNeeded(oidc))
            ? Check.REQUEST_PROMPT
            : Check.NO_NEED_TO_PROMPT,
        ),
      );

  // For the app every time. Any app on the phone can use its name and its private
  // address, so a browser that is still signed in must not be enough to get a code
  // (ADR-0018).
  askIf(
    'app_always_asks',
    ({ client, result }) =>
      client?.clientId === APP_CLIENT.client_id && !result?.login,
  );

  // After a new password, for everyone who signed in before it. A reset deletes what is
  // stored, but it can't know of a sign-in that is just under way. Sign-ins are dated in
  // whole seconds: in doubt, it was before.
  askIf('password_changed', async ({ session }) => {
    if (!session?.accountId) return false;
    const password = await prisma.accountPassword.findUnique({
      where: { accountId: session.accountId },
      select: { updatedAt: true },
    });
    const signedInAt = (session.loginTs ?? 0) * 1000;
    return password !== null && signedInAt <= password.updatedAt.getTime();
  });
  return policy;
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The engine's error events for the endpoints we use (names from its source) */
const ERROR_EVENTS = [
  'authorization.error',
  'grant.error',
  'end_session.error',
  'userinfo.error',
  'revocation.error',
  'introspection.error',
  'discovery.error',
  'jwks.error',
] as const;

export interface ProviderOptions {
  env: Pick<
    Env,
    | 'NODE_ENV'
    | 'OIDC_ISSUER'
    | 'OIDC_API_AUDIENCE'
    | 'OIDC_JWKS'
    | 'OIDC_COOKIE_KEYS'
  >;
  prisma: PrismaClient;
  logger: LoggerService;
}

export function createProvider({
  env,
  prisma,
  logger,
}: ProviderOptions): Provider {
  const configuration: Configuration = {
    adapter: oidcPayloadAdapterFactory(
      prisma,
      // The argument is the internal detail (logged), not the client's message
      () =>
        new errors.InvalidGrant(
          'already consumed by a concurrent request; grant revoked',
        ),
    ),
    jwks: env.OIDC_JWKS,
    cookies: { keys: env.OIDC_COOKIE_KEYS },

    // Anyone can run fitadel-dev, so it never exists in production
    clients:
      env.NODE_ENV === 'production' ? [APP_CLIENT] : [APP_CLIENT, DEV_CLIENT],
    // Authorization code flow only: no implicit or hybrid tokens in the redirect
    responseTypes: ['code'],
    // PKCE for every client, confidential ones included (OAuth 2.1)
    pkce: { required: () => true },

    scopes: ['openid', 'offline_access', 'email', 'profile', API_SCOPE],
    claims: {
      openid: ['sub'],
      email: ['email', 'email_verified'],
      profile: ['name'],
    },
    findAccount: async (_ctx, sub) => {
      // sub comes from our own sessions and tokens, but a malformed one must be "no
      // account", not a database error
      if (!UUID.test(sub)) return undefined;
      const account = await prisma.account.findUnique({ where: { id: sub } });
      if (!account) return undefined;
      return {
        accountId: account.id,
        claims: () => ({
          sub: account.id,
          email: account.email,
          email_verified: account.emailVerifiedAt !== null,
          name: account.displayName ?? undefined,
        }),
      } satisfies Account;
    },
    // Roles go into access tokens, read at issue time: a role change takes effect at
    // the next refresh (docs/architecture/authentication.md)
    extraTokenClaims: async (_ctx, token) => {
      if (token.kind !== 'AccessToken' || !token.accountId) return undefined;
      const roles = await prisma.accountRole.findMany({
        where: { accountId: token.accountId },
        select: { role: true },
      });
      return { roles: roles.map(({ role }) => role) };
    },

    ttl: {
      AccessToken: ACCESS_TOKEN_TTL,
      AuthorizationCode: 60,
      IdToken: 10 * 60,
      Interaction: 60 * 60,
      Session: 14 * DAY,
      // A sign-in ends without use (every renewal brings a new refresh token), and at the
      // latest together with its grant
      RefreshToken: daysFor({ app: 90, others: 14 }),
      Grant: daysFor({ app: 365, others: 14 }),
    },

    // Only the grant of this very sign-in counts, because every sign-in gets its own
    // (InteractionController.consent). The engine would start from the browser's last one
    // and ask for what that lacks: a new grant with only the rest lacks the other half,
    // and so on without end.
    loadExistingGrant: async ({ oidc }) => {
      const grantId = oidc.result?.consent?.grantId;
      return grantId ? oidc.provider.Grant.find(grantId) : undefined;
    },

    // Our own screens (InteractionController) instead of the built-in development ones
    interactions: {
      policy: signInPolicy(prisma),
      url: (_ctx, interaction) => `/interaction/${interaction.uid}`,
    },
    renderError: providerPages.renderError,

    features: {
      devInteractions: { enabled: false },
      rpInitiatedLogout: {
        enabled: true,
        logoutSource: providerPages.logoutSource,
        postLogoutSuccessSource: providerPages.postLogoutSuccessSource,
      },
      // How the app signs out (RFC 7009). For the token of another client, the answer is
      // the same as for one that doesn't exist.
      revocation: {
        enabled: true,
        allowedPolicy: (_ctx, client, token) =>
          token.clientId === client.clientId,
      },
      // Access tokens are JWTs for our API, verified locally by the gateway and services
      resourceIndicators: {
        enabled: true,
        defaultResource: () => env.OIDC_API_AUDIENCE,
        useGrantedResource: () => true,
        getResourceServerInfo: (_ctx, resource) => {
          if (resource !== env.OIDC_API_AUDIENCE) {
            throw new errors.InvalidTarget();
          }
          return {
            scope: API_SCOPE,
            audience: env.OIDC_API_AUDIENCE,
            accessTokenFormat: 'jwt',
            accessTokenTTL: ACCESS_TOKEN_TTL,
            jwt: { sign: { alg: 'ES256' } },
          };
        },
      },
    },
  };

  const provider = new Provider(env.OIDC_ISSUER, configuration);

  // Every failure reaches the client as a generic error (e.g. invalid_grant), so the
  // real cause is only here. Log the error and its detail, never the request's
  // parameters: they hold codes, verifiers and tokens.
  // (EventEmitter: the type definitions don't list every event, e.g. authorization.error)
  for (const event of ERROR_EVENTS) {
    (provider as EventEmitter).on(
      event,
      (ctx: KoaContextWithOIDC, error: errors.OIDCProviderError) =>
        logger.warn(
          {
            event,
            error: error.error,
            detail: error.error_detail,
            client: ctx.oidc?.client?.clientId,
          },
          'OpenID Provider request failed',
        ),
    );
  }
  provider.on('server_error', (_ctx: KoaContextWithOIDC, error: Error) =>
    logger.error(error, 'OpenID Provider error'),
  );
  provider.on(
    'grant.revoked',
    ({ oidc }: KoaContextWithOIDC, grantId: string) => {
      const details = { grantId, client: oidc.client?.clientId };
      if (oidc.route === 'revocation') {
        logger.log(details, 'Signed out');
      } else {
        // A code or a token was used twice, so somebody else may have it
        logger.warn(details, 'Grant revoked');
      }
    },
  );

  return provider;
}
