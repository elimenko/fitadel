/**
 * Integration tests against a real, throwaway Postgres (Testcontainers).
 * Each run provisions the database with tools/db and applies the migrations, exactly
 * as a fresh environment would. Run with `nx run identity:integration` (needs Docker).
 */
import { ConfigService } from '@nestjs/config';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { Test } from '@nestjs/testing';
import { PrismaPg } from '@prisma/adapter-pg';
import {
  PostgreSqlContainer,
  type StartedPostgreSqlContainer,
} from '@testcontainers/postgresql';
import { execFileSync } from 'node:child_process';
import { createHash, randomBytes } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createServer as createHttpServer } from 'node:http';
import { join } from 'node:path';
import { decodeJwt, exportJWK, generateKeyPair, SignJWT } from 'jose';
import { Logger, PARAMS_PROVIDER_TOKEN } from 'nestjs-pino';
import { Client } from 'pg';
import { AccountService } from './account/account.service';
import { PasswordHasher } from './account/password-hasher';
import { PasswordPolicy } from './account/password-policy';
import { PasswordResetService } from './account/password-reset.service';
import { RegistrationService } from './account/registration.service';
import { type Env, envSchema, validateEnv } from './config/env';
import { PublicUrl } from './config/public-url';
import { EmailOutboxSender, enqueueEmail } from './email/email-outbox';
import {
  FEDERATION_TTL_MS,
  FederationService,
} from './federation/federation.service';
import { GoogleClient } from './federation/google-client';
import { type EmailMessage, Mailer } from './email/mailer';
import { PrismaClient } from './generated/prisma/client';
import type { PrismaService } from './prisma/prisma.service';
import { RateLimiter } from './rate-limit/rate-limiter';
import {
  deleteExpiredOidcPayloads,
  oidcPayloadAdapterFactory,
} from './oidc/oidc-payload-adapter';
import { createProvider } from './oidc/provider';

const workspaceRoot = join(__dirname, '../../../..');
const projectRoot = join(__dirname, '..');

/** The same pinned image as local development (compose.yaml is the single source). */
function postgresImage(): string {
  const compose = readFileSync(join(workspaceRoot, 'compose.yaml'), 'utf8');
  const image = /image:\s*(postgres:\S+)/.exec(compose)?.[1];
  if (!image) throw new Error('No postgres image found in compose.yaml');
  return image;
}

const passwords = {
  migrator: randomBytes(16).toString('hex'),
  app: randomBytes(16).toString('hex'),
  reader: randomBytes(16).toString('hex'),
};

let container: StartedPostgreSqlContainer;
let urls: { migrator: string; app: string; reader: string };

/** Runs the Prisma CLI as identity_migrator; throws on a non-zero exit code. */
function prisma(...args: string[]): string {
  return execFileSync(
    process.execPath,
    [require.resolve('prisma/build/index.js'), ...args],
    {
      cwd: projectRoot,
      env: {
        ...process.env,
        MIGRATION_DATABASE_URL: urls.migrator,
        CHECKPOINT_DISABLE: '1',
      },
      encoding: 'utf8',
    },
  );
}

/** Runs one query as the given role and closes the connection. */
async function queryAs(url: string, sql: string) {
  const client = new Client({ connectionString: url });
  await client.connect();
  try {
    return await client.query(sql);
  } finally {
    await client.end();
  }
}

/** The newest link to this page in an email to this address */
async function linkFor(
  db: PrismaClient,
  email: string,
  page: 'verify-email' | 'reset-password',
): Promise<URL> {
  const { textBody } = await db.emailOutbox.findFirstOrThrow({
    where: { recipient: email, textBody: { contains: `/${page}?` } },
    orderBy: { createdAt: 'desc' },
  });
  return new URL(new RegExp(`http\\S+/${page}\\S+`).exec(textBody)?.[0] ?? '');
}

const tokenOf = (link: URL) =>
  new URLSearchParams(link.hash.slice(1)).get('token') ?? '';

const linkTokenFor = async (...link: Parameters<typeof linkFor>) =>
  tokenOf(await linkFor(...link));

/** What a browser does: keeps cookies, asks for HTML and says which languages it speaks */
class Browser {
  private readonly cookies: Map<string, string>;

  constructor(
    private readonly origin: string,
    cookies: Record<string, string> = {},
    private readonly languages = '*',
  ) {
    this.cookies = new Map(Object.entries(cookies));
  }

  /** One request; redirects are followed by hand */
  async visit(path: string, form?: Record<string, string>) {
    const response = await fetch(new URL(path, this.origin), {
      method: form ? 'POST' : 'GET',
      body: form && new URLSearchParams(form),
      headers: {
        accept: 'text/html',
        'accept-language': this.languages,
        cookie: [...this.cookies].map((cookie) => cookie.join('=')).join('; '),
      },
      redirect: 'manual',
    });
    for (const cookie of response.headers.getSetCookie()) {
      const [, name, value] = /^([^=]+)=([^;]*)/.exec(cookie) ?? [];
      this.cookies.set(name, value);
    }
    return {
      status: response.status,
      location: response.headers.get('location') ?? '',
      policy: response.headers.get('content-security-policy'),
      html: await response.text(),
    };
  }

  /**
   * Goes on by itself, over redirects and pages that send their own form, up to a page
   * for people or to an address of an app. Gives up after 20 of them, as browsers do.
   */
  async open(path: string, form?: Record<string, string>) {
    let answer = await this.visit(path, form);
    for (let times = 0; times < 20; times++) {
      if (answer.location) {
        const { origin } = new URL(answer.location, this.origin);
        if (origin !== this.origin) return answer;
        answer = await this.visit(answer.location);
      } else if (answer.html.includes('document.forms[0].submit()')) {
        const [, action] =
          /<form [^>]*action="([^"]*)"/.exec(answer.html) ?? [];
        const fields = answer.html.matchAll(/ name="([^"]*)" value="([^"]*)"/g);
        answer = await this.visit(
          action,
          Object.fromEntries(
            [...fields].map(([, name, value]) => [name, value]),
          ),
        );
      } else {
        return answer;
      }
    }
    throw new Error('Too many redirects');
  }
}

beforeAll(async () => {
  container = await new PostgreSqlContainer(postgresImage())
    .withEnvironment({
      IDENTITY_MIGRATOR_PASSWORD: passwords.migrator,
      IDENTITY_APP_PASSWORD: passwords.app,
      IDENTITY_READER_PASSWORD: passwords.reader,
    })
    // An empty volume runs these on first start, like a fresh local or cloud setup
    .withCopyFilesToContainer(
      ['identity.sh', 'identity.psql'].map((file) => ({
        source: join(workspaceRoot, 'tools/db', file),
        target: `/docker-entrypoint-initdb.d/${file}`,
      })),
    )
    .start();

  const server = `${container.getHost()}:${container.getPort()}`;
  urls = {
    migrator: `postgresql://identity_migrator:${passwords.migrator}@${server}/identity`,
    app: `postgresql://identity_app:${passwords.app}@${server}/identity`,
    reader: `postgresql://identity_reader:${passwords.reader}@${server}/identity`,
  };
  prisma('migrate', 'deploy');
});

afterAll(async () => {
  await container?.stop();
});

describe('database', () => {
  it('matches schema.prisma after migrating (no drift)', () => {
    // --exit-code: 0 = no difference, 2 = drift (execFileSync throws)
    expect(() =>
      prisma(
        'migrate',
        'diff',
        '--from-config-datasource',
        '--to-schema',
        'prisma/schema.prisma',
        '--exit-code',
      ),
    ).not.toThrow();
  });

  it('denies schema changes to the runtime role', async () => {
    await expect(queryAs(urls.app, 'DROP TABLE account')).rejects.toThrow(
      /must be owner/,
    );
  });

  it('shows the reader only the tables granted to it', async () => {
    await expect(
      queryAs(urls.reader, 'SELECT count(*) FROM account'),
    ).resolves.toBeDefined();
    for (const secret of [
      'account_password',
      'oidc_payload',
      'rate_limit',
      'email_outbox',
      'pending_registration',
      'password_reset',
    ]) {
      await expect(
        queryAs(urls.reader, `SELECT count(*) FROM ${secret}`),
      ).rejects.toThrow(/permission denied/);
    }
  });
});

describe('oidc-provider storage', () => {
  class AlreadyConsumed extends Error {}

  let db: PrismaClient;
  const adapterFor = (model: string) =>
    oidcPayloadAdapterFactory(db, () => new AlreadyConsumed())(model);
  const token = () => randomBytes(32).toString('base64url');

  beforeAll(() => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
  });

  afterAll(async () => {
    await db.$disconnect();
  });

  it('stores only the SHA-256 of ids, never the ids themselves', async () => {
    const id = token();
    await adapterFor('RefreshToken').upsert(
      id,
      { jti: id, accountId: 'a', grantId: 'g' },
      60,
    );

    const { rows } = await queryAs(
      urls.app,
      "SELECT id, payload::text FROM oidc_payload WHERE model = 'RefreshToken'",
    );
    expect(rows).toHaveLength(1);
    expect(rows[0].id).toEqual(createHash('sha256').update(id).digest());
    expect(rows[0].payload).not.toContain(id);
    expect(await adapterFor('RefreshToken').find(id)).toEqual({
      jti: id,
      accountId: 'a',
      grantId: 'g',
    });
  });

  it('keeps models apart and finds sessions by uid', async () => {
    const id = token();
    await adapterFor('Session').upsert(
      id,
      { uid: 'uid-1', accountId: 'a' },
      60,
    );

    expect(await adapterFor('Interaction').find(id)).toBeUndefined();
    expect(await adapterFor('Session').findByUid('uid-1')).toMatchObject({
      accountId: 'a',
    });
  });

  it('treats expired rows as missing and deletes them in the cleanup', async () => {
    const expired = token();
    const live = token();
    const code = adapterFor('AuthorizationCode');
    await code.upsert(expired, { grantId: 'g-expired' }, 60);
    await code.upsert(live, { grantId: 'g-live' }, 60);
    await db.oidcPayload.updateMany({
      where: { grantId: 'g-expired' },
      data: { expiresAt: new Date(Date.now() - 1000) },
    });

    expect(await code.find(expired)).toBeUndefined();
    expect(await deleteExpiredOidcPayloads(db)).toBe(1);
    expect(await code.find(live)).toBeDefined();
  });

  it('reports consumption through the payload', async () => {
    const id = token();
    const code = adapterFor('AuthorizationCode');
    await code.upsert(id, { grantId: 'g-once' }, 60);

    await code.consume(id);

    expect((await code.find(id))?.consumed).toEqual(expect.any(Number));
  });

  it('lets exactly one of two concurrent consumes win, and revokes the grant', async () => {
    const grantId = 'g-race';
    const code = token();
    const refresh = token();
    await adapterFor('Grant').upsert(grantId, { accountId: 'a' }, 60);
    await adapterFor('AuthorizationCode').upsert(code, { grantId }, 60);
    await adapterFor('RefreshToken').upsert(refresh, { grantId }, 60);

    // Two token requests with the same code, both past the engine's `consumed` check
    const results = await Promise.allSettled([
      adapterFor('AuthorizationCode').consume(code),
      adapterFor('AuthorizationCode').consume(code),
    ]);

    expect(results.map((r) => r.status).sort()).toEqual([
      'fulfilled',
      'rejected',
    ]);
    const loser = results.find((r) => r.status === 'rejected');
    expect(loser?.reason).toBeInstanceOf(AlreadyConsumed);
    // The winner's tokens die with the grant, like on a sequential reuse
    expect(await adapterFor('Grant').find(grantId)).toBeUndefined();
    expect(await adapterFor('RefreshToken').find(refresh)).toBeUndefined();
  });

  it('revokes one model of a grant at a time, as the engine asks', async () => {
    const code = token();
    const refresh = token();
    await adapterFor('AuthorizationCode').upsert(code, { grantId: 'g-r' }, 60);
    await adapterFor('RefreshToken').upsert(refresh, { grantId: 'g-r' }, 60);

    await adapterFor('RefreshToken').revokeByGrantId('g-r');

    expect(await adapterFor('RefreshToken').find(refresh)).toBeUndefined();
    expect(await adapterFor('AuthorizationCode').find(code)).toBeDefined();
  });
});

describe("oidc-provider's own pages", () => {
  let db: PrismaClient;
  let browser: Browser;
  const server = createHttpServer();

  const authorize = (clientId: string) =>
    `/auth?${new URLSearchParams({
      client_id: clientId,
      response_type: 'code',
      redirect_uri: 'http://127.0.0.1/',
      scope: 'openid',
      code_challenge: createHash('sha256')
        .update('verifier')
        .digest('base64url'),
      code_challenge_method: 'S256',
    })}`;

  beforeAll(async () => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    const { id } = await db.account.create({
      data: { email: 'pages@fitadel.local', emailVerifiedAt: new Date() },
    });
    const { privateKey } = await generateKeyPair('ES256', {
      extractable: true,
    });
    const provider = createProvider({
      env: {
        NODE_ENV: 'test',
        OIDC_ISSUER: 'http://127.0.0.1',
        OIDC_API_AUDIENCE: 'https://api.fitadel.local',
        OIDC_JWKS: envSchema.shape.OIDC_JWKS.parse(
          JSON.stringify({
            keys: [{ ...(await exportJWK(privateKey)), kid: 'k1' }],
          }),
        ),
        OIDC_COOKIE_KEYS: ['test'],
      },
      prisma: db,
      logger: { log: jest.fn(), warn: jest.fn(), error: jest.fn() },
    });
    server.on('request', (req, res) =>
      req.url?.startsWith('/interaction/')
        ? // Signing in is not the subject here
          provider.interactionFinished(req, res, { login: { accountId: id } })
        : provider.callback()(req, res),
    );
    await new Promise<void>((resolve) =>
      server.listen(0, '127.0.0.1', resolve),
    );
    const { port } = server.address() as { port: number };
    browser = new Browser(`http://127.0.0.1:${port}`);
  });

  afterAll(async () => {
    await new Promise((resolve) => server.close(resolve));
    await db.$disconnect();
  });

  it('shows an error that has no app to go to', async () => {
    const page = await browser.visit(authorize('unknown'));

    expect(page.status).toBe(400);
    expect(page.html).toContain('Something went wrong');
    expect(page.html).toContain('invalid_client');
    expect(page.policy).toContain("default-src 'none'");
  });

  it('signs out with our button in its form', async () => {
    const start = await browser.visit(authorize('fitadel-dev'));
    const signIn = await browser.visit(start.location);
    await browser.visit(signIn.location);
    const session = { where: { model: 'Session' } };
    const before = await db.oidcPayload.count(session);

    const question = await browser.visit('/session/end');
    expect(question.html).toContain('Sign out?');
    expect(question.policy).toContain("default-src 'none'");
    /** An attribute of the first element of a kind; React chooses their order */
    const attribute = (element: string, name: string) => {
      const [tag] = new RegExp(`<${element} [^>]*>`).exec(question.html) ?? [];
      return new RegExp(` ${name}="([^"]*)"`).exec(tag ?? '')?.[1] ?? '';
    };
    expect(attribute('form', 'id')).not.toBe('');
    expect(attribute('button', 'form')).toBe(attribute('form', 'id'));

    const answer = await browser.visit(attribute('form', 'action'), {
      [attribute('input', 'name')]: attribute('input', 'value'),
      [attribute('button', 'name')]: attribute('button', 'value'),
    });
    expect(await db.oidcPayload.count(session)).toBe(before - 1);

    const done = await browser.visit(answer.location);
    expect(done.status).toBe(200);
    expect(done.html).toContain('You&#x27;re signed out');
    expect(done.policy).toContain("default-src 'none'");
  });
});

describe('registration', () => {
  let db: PrismaClient;
  let accounts: AccountService;
  let registrations: RegistrationService;
  const password = 'river cat lantern';

  const confirmTokenFor = (email: string) =>
    linkTokenFor(db, email, 'verify-email');

  beforeAll(() => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    const prismaService = db as unknown as PrismaService;
    const hasher = new PasswordHasher();
    accounts = new AccountService(prismaService, hasher);
    registrations = new RegistrationService(
      prismaService,
      hasher,
      new PublicUrl('http://localhost:3010/oidc'),
    );
  });

  afterAll(async () => {
    await db.$disconnect();
  });

  it('creates the account only when the link is confirmed, verified', async () => {
    await registrations.start({
      email: ' New@Fitadel.LOCAL',
      password,
      displayName: 'New User',
      language: 'en',
    });
    expect(
      await db.account.count({ where: { email: 'new@fitadel.local' } }),
    ).toBe(0);
    const pending = await queryAs(
      urls.app,
      "SELECT token_hash, password_hash FROM pending_registration WHERE email = 'new@fitadel.local'",
    );
    const token = await confirmTokenFor('new@fitadel.local');
    // Only hashes are stored: the token's and the password's
    expect(pending.rows[0].token_hash).toEqual(
      createHash('sha256').update(token).digest(),
    );
    expect(pending.rows[0].password_hash).toMatch(/^\$argon2id\$/);

    const result = await registrations.confirm(token);

    expect(result).toEqual({
      status: 'confirmed',
      accountId: expect.any(String),
    });
    const account = await db.account.findUniqueOrThrow({
      where: { email: 'new@fitadel.local' },
    });
    expect(account.emailVerifiedAt).not.toBeNull();
    expect(account.displayName).toBe('New User');
    expect(await accounts.signIn('NEW@fitadel.local', password)).toBe(
      account.id,
    );
    // The link works once
    expect(await registrations.confirm(token)).toEqual({ status: 'invalid' });
  });

  it('sends a taken address the other email and starts nothing', async () => {
    await registrations.start({
      email: 'new@fitadel.local',
      password,
      language: 'en',
    });

    const email = await db.emailOutbox.findFirstOrThrow({
      where: { recipient: 'new@fitadel.local' },
      orderBy: { createdAt: 'desc' },
    });
    expect(email.subject).toBe('You already have a Fitadel account');
    expect(email.textBody).not.toContain('token=');
    expect(
      await db.pendingRegistration.count({
        where: { email: 'new@fitadel.local' },
      }),
    ).toBe(0);
  });

  it('refuses an expired link, and the cleanup deletes it', async () => {
    const dayAndAHourAgo = new Date(Date.now() - 25 * 60 * 60 * 1000);
    await registrations.start(
      { email: 'late@fitadel.local', password, language: 'en' },
      dayAndAHourAgo,
    );
    const token = await confirmTokenFor('late@fitadel.local');

    expect(await registrations.confirm(token)).toEqual({ status: 'invalid' });
    expect(await registrations.deleteExpired()).toBeGreaterThan(0);
    expect(
      await db.pendingRegistration.count({
        where: { email: 'late@fitadel.local' },
      }),
    ).toBe(0);
  });

  it('uses a link once when it is confirmed twice at once', async () => {
    await registrations.start({
      email: 'double@fitadel.local',
      password,
      language: 'en',
    });
    const token = await confirmTokenFor('double@fitadel.local');

    const results = await Promise.all([
      registrations.confirm(token),
      registrations.confirm(token),
    ]);

    expect(results.map((r) => r.status).sort()).toEqual([
      'confirmed',
      'invalid',
    ]);
    expect(
      await db.account.count({ where: { email: 'double@fitadel.local' } }),
    ).toBe(1);
  });

  it('creates one account when two links for one email are confirmed at once', async () => {
    await registrations.start({
      email: 'twin@fitadel.local',
      password,
      language: 'en',
    });
    const first = await confirmTokenFor('twin@fitadel.local');
    await registrations.start({
      email: 'twin@fitadel.local',
      password,
      language: 'en',
    });
    const second = await confirmTokenFor('twin@fitadel.local');
    expect(second).not.toBe(first);

    const results = await Promise.all([
      registrations.confirm(first),
      registrations.confirm(second),
    ]);

    // The loser finds the account taken, or its link already deleted by the winner
    expect(results.filter((r) => r.status === 'confirmed')).toHaveLength(1);
    expect(
      await db.account.count({ where: { email: 'twin@fitadel.local' } }),
    ).toBe(1);
    expect(
      await db.pendingRegistration.count({
        where: { email: 'twin@fitadel.local' },
      }),
    ).toBe(0);
  });
});

describe('password reset', () => {
  let db: PrismaClient;
  let accounts: AccountService;
  let resets: PasswordResetService;
  const hasher = new PasswordHasher();
  const oldPassword = 'old river cat';
  const newPassword = 'new lantern moss';

  async function createAccount(email: string, verified = true) {
    return db.account.create({
      data: {
        email,
        emailVerifiedAt: verified ? new Date() : null,
        password: { create: { hash: await hasher.hash(oldPassword) } },
      },
    });
  }

  const resetTokenFor = (email: string) =>
    linkTokenFor(db, email, 'reset-password');

  beforeAll(() => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    const prismaService = db as unknown as PrismaService;
    accounts = new AccountService(prismaService, hasher);
    resets = new PasswordResetService(
      prismaService,
      hasher,
      new PublicUrl('http://localhost:3010/oidc'),
    );
  });

  afterAll(async () => {
    await db.$disconnect();
  });

  it('replaces the password, verifies the email and signs out everywhere', async () => {
    const account = await createAccount('reset@fitadel.local', false);
    const other = await createAccount('bystander@fitadel.local');
    const adapter = (model: string) =>
      oidcPayloadAdapterFactory(db, () => new Error('consumed'))(model);
    const id = () => randomBytes(32).toString('base64url');
    // What a signed-in browser and an app holding a refresh token leave behind
    await adapter('Session').upsert(
      id(),
      { uid: id(), accountId: account.id },
      60,
    );
    await adapter('Grant').upsert(id(), { accountId: account.id }, 60);
    await adapter('RefreshToken').upsert(
      id(),
      { accountId: account.id, grantId: 'g-reset' },
      60,
    );
    await adapter('Session').upsert(
      id(),
      { uid: id(), accountId: other.id },
      60,
    );

    await resets.request(' Reset@Fitadel.LOCAL', 'en');
    const token = await resetTokenFor('reset@fitadel.local');
    expect(await resets.isValid(token)).toBe(true);
    // Only the hash is stored
    const stored = await db.passwordReset.findFirstOrThrow({
      where: { accountId: account.id },
    });
    expect(Buffer.from(stored.tokenHash)).toEqual(
      createHash('sha256').update(token).digest(),
    );

    expect(await resets.reset(token, newPassword, 'en')).toEqual({
      status: 'changed',
      accountId: account.id,
    });

    expect(
      await accounts.signIn('reset@fitadel.local', oldPassword),
    ).toBeUndefined();
    expect(await accounts.signIn('reset@fitadel.local', newPassword)).toBe(
      account.id,
    );
    expect(
      (await db.account.findUniqueOrThrow({ where: { id: account.id } }))
        .emailVerifiedAt,
    ).not.toBeNull();
    const { rows } = await queryAs(
      urls.app,
      `SELECT payload->>'accountId' AS account FROM oidc_payload
       WHERE payload->>'accountId' IN ('${account.id}', '${other.id}')`,
    );
    expect(rows).toEqual([{ account: other.id }]);
    expect(
      await db.emailOutbox.count({
        where: {
          recipient: 'reset@fitadel.local',
          subject: 'Your Fitadel password was changed',
        },
      }),
    ).toBe(1);
    // The link works once
    expect(await resets.isValid(token)).toBe(false);
    expect(await resets.reset(token, 'third lantern moss', 'en')).toEqual({
      status: 'invalid',
    });
  });

  it('sends an unknown address the other email and stores no token', async () => {
    await resets.request('nobody-here@fitadel.local', 'ru');

    const email = await db.emailOutbox.findFirstOrThrow({
      where: { recipient: 'nobody-here@fitadel.local' },
    });
    expect(email.subject).toBe('Нет аккаунта Fitadel с этим адресом');
    expect(email.textBody).not.toContain('token=');
  });

  it('refuses a link after 30 minutes, and the cleanup deletes it', async () => {
    await createAccount('slow@fitadel.local');
    await resets.request(
      'slow@fitadel.local',
      'en',
      new Date(Date.now() - 31 * 60 * 1000),
    );
    const token = await resetTokenFor('slow@fitadel.local');

    expect(await resets.isValid(token)).toBe(false);
    expect(await resets.reset(token, newPassword, 'en')).toEqual({
      status: 'invalid',
    });
    expect(await resets.deleteExpired()).toBeGreaterThan(0);
    expect(
      await accounts.signIn('slow@fitadel.local', oldPassword),
    ).toBeDefined();
  });

  it('lets one of two links of an account win when both are used at once', async () => {
    const account = await createAccount('two-links@fitadel.local');
    await resets.request('two-links@fitadel.local', 'en');
    const first = await resetTokenFor('two-links@fitadel.local');
    await resets.request('two-links@fitadel.local', 'en');
    const second = await resetTokenFor('two-links@fitadel.local');

    const results = await Promise.all([
      resets.reset(first, newPassword, 'en'),
      resets.reset(second, 'other lantern moss', 'en'),
    ]);

    // One wins; the other finds its link deleted. (Each hashes its password first, so
    // they rarely overlap here; the next test pins down the lock that makes it safe.)
    expect(results.map((r) => r.status).sort()).toEqual(['changed', 'invalid']);
    expect(
      await db.passwordReset.count({ where: { accountId: account.id } }),
    ).toBe(0);
  });

  it('waits for a concurrent reset of the account before touching anything', async () => {
    const account = await createAccount('locked@fitadel.local');
    await resets.request('locked@fitadel.local', 'en');
    const token = await resetTokenFor('locked@fitadel.local');
    // Another reset of this account, caught after taking the account lock
    const other = new Client({ connectionString: urls.app });
    await other.connect();
    await other.query('BEGIN');
    await other.query('SELECT 1 FROM account WHERE id = $1 FOR UPDATE', [
      account.id,
    ]);

    const resetting = resets.reset(token, newPassword, 'en');
    await new Promise((resolve) => setTimeout(resolve, 500));
    // Still waiting: its link and the old password are untouched. Without the lock it
    // would go ahead, and two resets of one account could deadlock (each holding its
    // own link's row, then waiting for the other's)
    expect(
      await db.passwordReset.count({ where: { accountId: account.id } }),
    ).toBe(1);
    expect(await accounts.signIn('locked@fitadel.local', oldPassword)).toBe(
      account.id,
    );

    await other.query('COMMIT');
    await other.end();
    expect((await resetting).status).toBe('changed');
  });
});

describe('rate limits', () => {
  let db: PrismaClient;
  let limiter: RateLimiter;
  const limit = { max: 10, windowMs: 15 * 60 * 1000 };
  const now = new Date('2026-10-31T12:01:00Z');

  beforeAll(() => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    limiter = new RateLimiter(db as unknown as PrismaService);
  });

  afterAll(async () => {
    await db.$disconnect();
  });

  it('allows exactly max of a simultaneous burst', async () => {
    const results = await Promise.all(
      Array.from({ length: 25 }, () => limiter.attempt('burst', limit, now)),
    );

    expect(results.filter((r) => r.allowed)).toHaveLength(10);
    const blocked = results.find((r) => !r.allowed);
    // 12:01 in the 12:00–12:15 window: 14 minutes left
    expect(blocked).toEqual({ allowed: false, retryAfterSeconds: 14 * 60 });
  });

  it('counts only failures when slots are given back', async () => {
    for (let i = 0; i < 30; i++) {
      const attempt = await limiter.attempt('successes', limit, now);
      expect(attempt.allowed).toBe(true);
      if (attempt.allowed) await attempt.release();
    }
  });

  it('starts over in the next window and deletes old windows', async () => {
    for (let i = 0; i < 10; i++) await limiter.attempt('window', limit, now);
    expect((await limiter.attempt('window', limit, now)).allowed).toBe(false);

    const later = new Date('2026-10-31T12:15:00Z');
    expect((await limiter.attempt('window', limit, later)).allowed).toBe(true);

    const tomorrow = new Date('2026-11-01T12:10:00Z');
    expect(await limiter.deleteOld(tomorrow)).toBeGreaterThan(0);
    expect(await db.rateLimit.count({ where: { key: 'window' } })).toBe(1);
  });
});

describe('email outbox', () => {
  let db: PrismaClient;
  const message = (to: string) => ({ to, subject: 'Hi', text: 'Hello' });

  /** Records what it sends, or throws `error` instead */
  class FakeMailer extends Mailer {
    sent: string[] = [];
    error?: object;
    async send({ to }: EmailMessage) {
      await new Promise((resolve) => setTimeout(resolve, 5));
      if (this.error) throw this.error;
      this.sent.push(to);
    }
  }
  const senderWith = (mailer: Mailer) =>
    new EmailOutboxSender(db as unknown as PrismaService, mailer);

  beforeAll(() => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
  });

  beforeEach(async () => {
    await db.emailOutbox.deleteMany();
  });

  afterAll(async () => {
    await db.$disconnect();
  });

  it('queues the email with the transaction, or not at all', async () => {
    await expect(
      db.$transaction(async (tx) => {
        await enqueueEmail(tx, message('rolled-back@example.com'));
        throw new Error('the token insert failed');
      }),
    ).rejects.toThrow('the token insert failed');
    expect(await db.emailOutbox.count()).toBe(0);

    await db.$transaction((tx) =>
      enqueueEmail(tx, message('committed@example.com')),
    );
    expect(await db.emailOutbox.count()).toBe(1);
  });

  it('skips rows another sender is claiming, instead of waiting and taking them too', async () => {
    for (let i = 0; i < 3; i++) {
      await enqueueEmail(db, message(`held${i}@example.com`));
    }
    // Another replica, caught in the middle of its claim: rows locked, not committed
    const other = new Client({ connectionString: urls.app });
    await other.connect();
    await other.query('BEGIN');
    await other.query(
      "UPDATE email_outbox SET attempts = attempts + 1, next_attempt_at = now() + interval '10 minutes'",
    );

    const mailer = new FakeMailer();
    const sending = senderWith(mailer).sendDue();
    await new Promise((resolve) => setTimeout(resolve, 200));
    await other.query('COMMIT');
    await other.end();

    // Without SKIP LOCKED the claim waits for the lock, then takes the rows anyway
    // (its subquery already saw them as due), and every email goes out twice
    expect(await sending).toEqual({ sent: 0, retrying: 0, failed: 0 });
    expect(mailer.sent).toEqual([]);
  });

  it('splits a backlog between senders, sending each email once', async () => {
    for (let i = 0; i < 15; i++) {
      await enqueueEmail(db, message(`user${i}@example.com`));
    }
    const [a, b] = [new FakeMailer(), new FakeMailer()];

    await Promise.all([senderWith(a).sendDue(), senderWith(b).sendDue()]);
    await Promise.all([senderWith(a).sendDue(), senderWith(b).sendDue()]);

    const sent = [...a.sent, ...b.sent];
    expect(sent).toHaveLength(15);
    expect(new Set(sent).size).toBe(15);
    expect(a.sent.length).toBeGreaterThan(0);
    expect(b.sent.length).toBeGreaterThan(0);
    expect(await db.emailOutbox.count()).toBe(0);
  });

  it('retries a failed send with backoff, then gives up', async () => {
    await enqueueEmail(db, message('flaky@example.com'));
    const mailer = new FakeMailer();
    mailer.error = Object.assign(new Error('connect ECONNREFUSED'), {
      code: 'ECONNECTION',
    });
    const sender = senderWith(mailer);
    let now = new Date();

    expect(await sender.sendDue(now)).toEqual({
      sent: 0,
      retrying: 1,
      failed: 0,
    });
    const row = await db.emailOutbox.findFirstOrThrow();
    expect(row).toMatchObject({
      attempts: 1,
      nextAttemptAt: new Date(now.getTime() + 30_000),
      lastError: 'connect ECONNREFUSED',
    });
    // Not due before the backoff has passed
    expect((await sender.sendDue(now)).retrying).toBe(0);

    // Attempts 2–5 fail too; attempt 6 is the last
    for (let attempt = 2; attempt <= 6; attempt++) {
      now = (await db.emailOutbox.findFirstOrThrow()).nextAttemptAt;
      const result = await sender.sendDue(now);
      expect(result).toEqual(
        attempt < 6
          ? { sent: 0, retrying: 1, failed: 0 }
          : { sent: 0, retrying: 0, failed: 1 },
      );
    }
    expect(await db.emailOutbox.count()).toBe(0);
  });

  it('gives up at once when the server refuses the message for good', async () => {
    await enqueueEmail(db, message('nobody@example.com'));
    const mailer = new FakeMailer();
    mailer.error = Object.assign(new Error('550 mailbox unavailable'), {
      responseCode: 550,
    });

    expect((await senderWith(mailer).sendDue()).failed).toBe(1);
    expect(await db.emailOutbox.count()).toBe(0);
  });

  it('sends a retried email once the server is back', async () => {
    await enqueueEmail(db, message('later@example.com'));
    const mailer = new FakeMailer();
    mailer.error = { code: 'ETIMEDOUT' };
    const sender = senderWith(mailer);
    await sender.sendDue();

    mailer.error = undefined;
    const { nextAttemptAt } = await db.emailOutbox.findFirstOrThrow();
    expect((await sender.sendDue(nextAttemptAt)).sent).toBe(1);
    expect(mailer.sent).toEqual(['later@example.com']);
  });
});

describe('sign-in with Google (a fake Google)', () => {
  const CLIENT_ID = 'fitadel-test.apps.googleusercontent.com';
  const REDIRECT_URI = 'http://localhost:8080/interaction/google/callback';
  let db: PrismaClient;
  let federation: FederationService;
  const fakeGoogle = {
    issuer: '',
    server: createHttpServer(),
    keys: undefined as unknown as Awaited<ReturnType<typeof generateKeyPair>>,
    /** Codes Google has handed out, with what the token endpoint must check */
    codes: new Map<
      string,
      { challenge: string; nonce: string; claims: Record<string, unknown> }
    >(),
  };

  /** The user signs in at Google, which redirects back with a code */
  function googleSignsIn(
    authorizationUrl: URL,
    claims: Record<string, unknown>,
  ) {
    const code = randomBytes(16).toString('hex');
    fakeGoogle.codes.set(code, {
      challenge: authorizationUrl.searchParams.get('code_challenge') ?? '',
      nonce: authorizationUrl.searchParams.get('nonce') ?? '',
      claims,
    });
    const callback = new URL(REDIRECT_URI);
    callback.searchParams.set('code', code);
    callback.searchParams.set(
      'state',
      authorizationUrl.searchParams.get('state') ?? '',
    );
    return callback;
  }

  const alice = (overrides: Record<string, unknown> = {}) => ({
    sub: '1000001',
    email: 'Alice@Gmail.com',
    email_verified: true,
    name: 'Alice',
    ...overrides,
  });

  /** One full round trip; returns the interaction uid the callback resolved to */
  async function signInWithGoogle(
    uid: string,
    claims: Record<string, unknown>,
  ) {
    const { url, state } = await federation.startGoogle(uid);
    return federation.finishGoogle(googleSignsIn(url, claims), state);
  }

  beforeAll(async () => {
    fakeGoogle.keys = await generateKeyPair('RS256');
    const jwk = { ...(await exportJWK(fakeGoogle.keys.publicKey)), kid: 'k1' };
    fakeGoogle.server.on('request', async (req, res) => {
      const json = (status: number, body: unknown) => {
        res.writeHead(status, { 'content-type': 'application/json' });
        res.end(JSON.stringify(body));
      };
      const path = new URL(req.url ?? '/', fakeGoogle.issuer).pathname;
      if (path === '/.well-known/openid-configuration') {
        return json(200, {
          issuer: fakeGoogle.issuer,
          authorization_endpoint: `${fakeGoogle.issuer}/auth`,
          token_endpoint: `${fakeGoogle.issuer}/token`,
          jwks_uri: `${fakeGoogle.issuer}/jwks`,
          response_types_supported: ['code'],
          subject_types_supported: ['public'],
          id_token_signing_alg_values_supported: ['RS256'],
          code_challenge_methods_supported: ['S256'],
        });
      }
      if (path === '/jwks') return json(200, { keys: [jwk] });
      if (path === '/token' && req.method === 'POST') {
        let body = '';
        for await (const chunk of req) body += chunk;
        const form = new URLSearchParams(body);
        const code = form.get('code') ?? '';
        const issued = fakeGoogle.codes.get(code);
        fakeGoogle.codes.delete(code);
        const challenge = createHash('sha256')
          .update(form.get('code_verifier') ?? '')
          .digest('base64url');
        if (
          !issued ||
          challenge !== issued.challenge ||
          form.get('redirect_uri') !== REDIRECT_URI
        ) {
          return json(400, { error: 'invalid_grant' });
        }
        const idToken = await new SignJWT({
          ...issued.claims,
          nonce: issued.nonce,
        })
          .setProtectedHeader({ alg: 'RS256', kid: 'k1' })
          .setIssuer(fakeGoogle.issuer)
          .setAudience(CLIENT_ID)
          .setIssuedAt()
          .setExpirationTime('5m')
          .sign(fakeGoogle.keys.privateKey);
        return json(200, {
          access_token: 'google-access-token',
          token_type: 'Bearer',
          expires_in: 3600,
          id_token: idToken,
        });
      }
      json(404, {});
    });
    await new Promise<void>((resolve) =>
      fakeGoogle.server.listen(0, '127.0.0.1', resolve),
    );
    const { port } = fakeGoogle.server.address() as { port: number };
    fakeGoogle.issuer = `http://127.0.0.1:${port}`;

    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    federation = new FederationService(
      db as unknown as PrismaService,
      new GoogleClient({
        issuer: fakeGoogle.issuer,
        clientId: CLIENT_ID,
        clientSecret: 'test-secret',
        redirectUri: REDIRECT_URI,
      }),
    );
  });

  afterAll(async () => {
    await db.$disconnect();
    await new Promise((resolve) => fakeGoogle.server.close(resolve));
  });

  it('creates a verified account for a new Google user, then signs them in again', async () => {
    expect(await signInWithGoogle('uid-new-1', alice())).toBe('uid-new-1');
    const first = await federation.resultFor('uid-new-1');
    expect(first).toMatchObject({ outcome: 'signed_in' });
    const accountId = (first as { accountId: string }).accountId;
    const account = await db.account.findUniqueOrThrow({
      where: { id: accountId },
      include: { identities: true, password: true },
    });
    expect(account).toMatchObject({
      email: 'alice@gmail.com',
      displayName: 'Alice',
      password: null,
      identities: [{ issuer: fakeGoogle.issuer, subject: '1000001' }],
    });
    expect(account.emailVerifiedAt).not.toBeNull();
    // Used up: picking it up twice finds nothing
    expect(await federation.resultFor('uid-new-1')).toBeUndefined();

    // Another sign-in, even with a changed email at Google: the same account
    await signInWithGoogle('uid-new-2', alice({ email: 'alice@new.example' }));
    expect(await federation.resultFor('uid-new-2')).toMatchObject({
      outcome: 'signed_in',
      accountId,
    });
    expect(
      await db.account.count({ where: { email: 'alice@new.example' } }),
    ).toBe(0);
  });

  it('dates a sign-in with its start, however long they take at Google', async () => {
    const start = new Date();
    const later = new Date(start.getTime() + 9 * 60_000);
    const { url, state } = await federation.startGoogle('uid-slow', start);

    await federation.finishGoogle(googleSignsIn(url, alice()), state, later);

    expect(await federation.resultFor('uid-slow', later)).toMatchObject({
      outcome: 'signed_in',
      startedAt: start,
    });
  });

  it('links an existing account only after its password sign-in', async () => {
    const owner = await db.account.create({
      data: { email: 'bob@gmail.com', emailVerifiedAt: new Date() },
    });
    const other = await db.account.create({
      data: { email: 'mallory@example.com', emailVerifiedAt: new Date() },
    });
    const bob = alice({ sub: '2000002', email: 'bob@gmail.com', name: 'Bob' });

    await signInWithGoogle('uid-link-1', bob);
    expect(await federation.resultFor('uid-link-1')).toEqual({
      outcome: 'link_required',
      email: 'bob@gmail.com',
    });
    expect(await federation.isLinkPending('uid-link-1')).toBe(true);
    // Signing in to another account in that interaction links nothing
    expect(await federation.linkAfterSignIn('uid-link-1', other.id)).toBe(
      false,
    );
    expect(await federation.isLinkPending('uid-link-1')).toBe(false);

    await signInWithGoogle('uid-link-2', bob);
    expect(await federation.linkAfterSignIn('uid-link-2', owner.id)).toBe(true);
    // A double submit of the password form links once
    expect(await federation.linkAfterSignIn('uid-link-2', owner.id)).toBe(
      false,
    );
    expect(
      await db.accountIdentity.findMany({ where: { accountId: owner.id } }),
    ).toMatchObject([{ subject: '2000002' }]);

    await signInWithGoogle('uid-link-3', bob);
    expect(await federation.resultFor('uid-link-3')).toMatchObject({
      outcome: 'signed_in',
      accountId: owner.id,
    });
  });

  it('refuses an email Google has not verified', async () => {
    await signInWithGoogle(
      'uid-unverified',
      alice({
        sub: '3000003',
        email: 'carol@example.com',
        email_verified: false,
      }),
    );
    expect(await federation.resultFor('uid-unverified')).toEqual({
      outcome: 'email_unverified',
    });
    expect(
      await db.account.count({ where: { email: 'carol@example.com' } }),
    ).toBe(0);
  });

  it('refuses a callback from another browser, a replay and an expired attempt', async () => {
    const { url, state } = await federation.startGoogle('uid-csrf');
    const callback = googleSignsIn(url, alice());
    // Another browser: no state cookie, or someone else's
    expect(await federation.finishGoogle(callback, undefined)).toBeUndefined();
    expect(
      await federation.finishGoogle(callback, 'x'.repeat(43)),
    ).toBeUndefined();
    // The right browser, once
    expect(await federation.finishGoogle(callback, state)).toBe('uid-csrf');
    expect(await federation.finishGoogle(callback, state)).toBeUndefined();

    const later = new Date(Date.now() + FEDERATION_TTL_MS + 1000);
    const expired = await federation.startGoogle('uid-expired');
    expect(
      await federation.finishGoogle(
        googleSignsIn(expired.url, alice()),
        expired.state,
        later,
      ),
    ).toBeUndefined();
  });

  it('reports a failure when Google returns an error or refuses the code', async () => {
    const { url, state } = await federation.startGoogle('uid-cancel');
    const cancelled = new URL(REDIRECT_URI);
    cancelled.searchParams.set('error', 'access_denied');
    cancelled.searchParams.set('state', url.searchParams.get('state') ?? '');
    expect(await federation.finishGoogle(cancelled, state)).toBe('uid-cancel');
    expect(await federation.resultFor('uid-cancel')).toEqual({
      outcome: 'failed',
    });

    // A code issued for another attempt: its PKCE challenge doesn't match
    const mine = await federation.startGoogle('uid-pkce');
    const theirs = await federation.startGoogle('uid-pkce-other');
    const stolen = googleSignsIn(theirs.url, alice());
    stolen.searchParams.set('state', mine.url.searchParams.get('state') ?? '');
    expect(await federation.finishGoogle(stolen, mine.state)).toBe('uid-pkce');
    expect(await federation.resultFor('uid-pkce')).toEqual({
      outcome: 'failed',
    });
  });
});

/** The whole service, the way main.ts starts it, with its real pages and its real log */
describe('signing in from an app', () => {
  const REDIRECT_URIS = {
    'fitadel-android': 'app.fitadel:/signed-in',
    'fitadel-dev': 'http://127.0.0.1/',
  };
  type ClientId = keyof typeof REDIRECT_URIS;
  const APP = 'fitadel-android';
  const ANNA = 'anna@fitadel.local';
  const BORIS = 'boris@fitadel.local';
  const DAY = 24 * 60 * 60 * 1000;
  const password = 'river cat lantern';

  let db: PrismaClient;
  let env: Env;
  let service: NestExpressApplication;
  let origin: string;
  let browser: Browser;
  let hash: string;
  const log: string[] = [];

  /** Somebody who chose their password yesterday */
  const createAccount = (email: string) =>
    db.account.create({
      data: {
        email,
        emailVerifiedAt: new Date(),
        password: {
          create: { hash, updatedAt: new Date(Date.now() - DAY) },
        },
      },
    });

  beforeAll(async () => {
    db = new PrismaClient({
      adapter: new PrismaPg({ connectionString: urls.app }),
    });
    hash = await new PasswordHasher().hash(password);
    await createAccount(ANNA);
    await createAccount(BORIS);
    const { privateKey } = await generateKeyPair('ES256', {
      extractable: true,
    });
    // Config is validated when AppModule is loaded, so set the env first
    Object.assign(process.env, {
      NODE_ENV: 'test',
      LOG_LEVEL: 'info',
      DATABASE_URL: urls.app,
      PASSWORD_BREACH_CHECK: 'disabled',
      OIDC_ISSUER: 'http://127.0.0.1/oidc',
      OIDC_JWKS: JSON.stringify({
        keys: [{ ...(await exportJWK(privateKey)), kid: 'k1' }],
      }),
      OIDC_COOKIE_KEYS: randomBytes(32).toString('hex'),
    });
    env = validateEnv(process.env);
    const { AppModule } = await import('./app/app.module.js');
    const { logOptions } = await import('./app/core.js');
    const { mountProvider } = await import('./oidc/oidc.module.js');
    const module = await Test.createTestingModule({ imports: [AppModule] })
      // The other tests' emails stay where they are
      .overrideProvider(EmailOutboxSender)
      .useValue({})
      .overrideProvider(PARAMS_PROVIDER_TOKEN)
      .useFactory({
        inject: [ConfigService],
        factory: (config: ConfigService<Env, true>) => ({
          pinoHttp: [
            logOptions(config),
            { write: (line: string) => log.push(line) },
          ],
        }),
      })
      .compile();
    service = module.createNestApplication<NestExpressApplication>();
    service.useLogger(service.get(Logger));
    mountProvider(service);
    await service.listen(0, '127.0.0.1');
    origin = await service.getUrl();
  });

  beforeEach(() => {
    browser = new Browser(origin);
    log.length = 0;
  });

  afterAll(async () => {
    await service?.close();
    await db.$disconnect();
  });

  /** The page an app opens in the browser, and what the app keeps for itself */
  function startSignIn(
    client: ClientId,
    params: Record<string, string | undefined> = {},
  ) {
    const verifier = randomBytes(32).toString('base64url');
    const query = new URLSearchParams({
      client_id: client,
      response_type: 'code',
      redirect_uri: REDIRECT_URIS[client],
      scope: 'openid offline_access email api',
      state: 'the-state',
      nonce: 'the-nonce',
      code_challenge: createHash('sha256').update(verifier).digest('base64url'),
      code_challenge_method: 'S256',
      prompt: 'login consent',
    });
    for (const [name, value] of Object.entries(params)) {
      if (value === undefined) query.delete(name);
      else query.set(name, value);
    }
    return { page: `/oidc/auth?${query}`, verifier };
  }

  /** Where the sign-in page sends the email and the password, if this is that page */
  const signInForm = (html: string) =>
    / action="(\/interaction\/[^"]*\/login)"/.exec(html)?.[1];

  /** Where the pages of this sign-in are */
  const pagesOf = (html: string) =>
    signInForm(html)?.replace('/login', '') ?? '';

  /** What Google's callback leaves for this sign-in, which began just now */
  const backFromGoogle = (
    pages: string,
    result: {
      outcome: string;
      accountId?: string;
      issuer?: string;
      subject?: string;
    },
  ) =>
    db.federationResult.create({
      data: {
        ...result,
        interactionUid: pages.split('/').at(-1) ?? '',
        startedAt: new Date(),
        expiresAt: new Date(Date.now() + 60_000),
      },
    });

  /** A request an app makes by itself, without the browser */
  async function ask(path: string, form: Record<string, string>) {
    const response = await fetch(`${origin}/oidc${path}`, {
      method: 'POST',
      body: new URLSearchParams(form),
    });
    const text = await response.text();
    return {
      status: response.status,
      body: (text ? JSON.parse(text) : {}) as Record<string, string>,
    };
  }

  const renew = (refreshToken: string, client: ClientId = APP) =>
    ask('/token', {
      grant_type: 'refresh_token',
      client_id: client,
      refresh_token: refreshToken,
    });

  const revoke = (token: string, client: ClientId = APP) =>
    ask('/token/revocation', { client_id: client, token });

  const ENDED = { status: 400, body: { error: 'invalid_grant' } };

  /** From the app to the page, with email and password back to the app, to its tokens */
  async function signIn(
    client: ClientId = APP,
    email = ANNA,
    params: Record<string, string> = {},
  ) {
    const { page, verifier } = startSignIn(client, params);
    const { html } = await browser.open(page);
    const { location } = await browser.open(signInForm(html) ?? '', {
      email,
      password,
    });
    const answer = new URL(location).searchParams;
    const code = answer.get('code') ?? '';
    const { status, body } = await ask('/token', {
      grant_type: 'authorization_code',
      client_id: client,
      redirect_uri: REDIRECT_URIS[client],
      code,
      code_verifier: verifier,
    });
    expect(status).toBe(200);
    return { location, code, verifier, ...body } as Record<
      | 'location'
      | 'code'
      | 'verifier'
      | 'id_token'
      | 'access_token'
      | 'refresh_token',
      string
    >;
  }

  it('gives the app an answer of its own and tokens for the API', async () => {
    const result = await signIn();

    expect(result.location).toMatch(/^app\.fitadel:\/signed-in\?/);
    expect(new URL(result.location).searchParams.get('state')).toBe(
      'the-state',
    );
    expect(decodeJwt(result.id_token)).toMatchObject({
      iss: env.OIDC_ISSUER,
      aud: APP,
      nonce: 'the-nonce',
      email: ANNA,
    });
    expect(decodeJwt(result.access_token)).toMatchObject({
      aud: env.OIDC_API_AUDIENCE,
      scope: 'api',
    });
  });

  it('gives the app all it asks for, where an earlier sign-in asked for less', async () => {
    await signIn(APP, ANNA, { scope: 'openid' });

    const { id_token, access_token, refresh_token } = await signIn();

    expect(decodeJwt(id_token)).toMatchObject({ email: ANNA });
    expect(decodeJwt(access_token)).toMatchObject({ scope: 'api' });
    expect(refresh_token).toBeTruthy();
  });

  it('stores no code or token that whoever reads the database could use', async () => {
    const { code, id_token, access_token, refresh_token } = await signIn();

    const { rows } = await queryAs(
      urls.app,
      'SELECT payload::text AS payload FROM oidc_payload',
    );
    const stored = rows.map(({ payload }) => payload).join('\n');
    expect(stored).toContain('fitadel-android');
    for (const secret of [code, id_token, access_token, refresh_token]) {
      expect(secret).toBeTruthy();
      expect(stored).not.toContain(secret);
    }
  });

  it("doesn't know a session without our signature on its cookie", async () => {
    await signIn('fitadel-dev');
    const { rows } = await queryAs(
      urls.app,
      "SELECT payload->>'jti' AS id FROM oidc_payload WHERE model = 'Session'",
    );
    expect(rows).not.toHaveLength(0);

    for (const { id } of rows) {
      const { html } = await new Browser(origin, { _session: id }).open(
        startSignIn('fitadel-dev', { prompt: undefined }).page,
      );
      expect(signInForm(html)).toBeDefined();
    }
  });

  it('sends nobody to another address in the name of the app', async () => {
    const { page } = startSignIn(APP, {
      redirect_uri: 'app.fitadel:/elsewhere',
    });

    const answer = await browser.open(page);

    expect(answer).toMatchObject({ status: 400, location: '' });
    expect(answer.html).toContain('invalid_redirect_uri');
  });

  it('knows the app in production, but not the tool for development', async () => {
    const { Client: clients } = createProvider({
      env: { ...env, NODE_ENV: 'production' },
      prisma: db,
      logger: { log: jest.fn(), warn: jest.fn(), error: jest.fn() },
    });

    expect(await clients.find('fitadel-android')).toBeDefined();
    expect(await clients.find('fitadel-dev')).toBeUndefined();
  });

  describe('how long a sign-in lasts', () => {
    let start: number;
    const goToDay = (day: number) => jest.setSystemTime(start + day * DAY);

    // Only the date is ours; timers and the network go on as always
    beforeEach(() => {
      jest.useFakeTimers({
        doNotFake: [
          'hrtime',
          'nextTick',
          'performance',
          'queueMicrotask',
          'setImmediate',
          'clearImmediate',
          'setInterval',
          'clearInterval',
          'setTimeout',
          'clearTimeout',
        ],
      });
      start = Date.now();
    });

    afterEach(() => jest.useRealTimers());

    /** Renews on each of these days; the last token */
    async function renewOn(days: number[], refreshToken: string) {
      for (const day of days) {
        goToDay(day);
        const { status, body } = await renew(refreshToken);
        expect({ day, status }).toEqual({ day, status: 200 });
        refreshToken = body.refresh_token;
      }
      return refreshToken;
    }

    it.each<{ client: ClientId; token: number; grant: number }>([
      { client: 'fitadel-android', token: 90, grant: 365 },
      { client: 'fitadel-dev', token: 14, grant: 14 },
    ])(
      'keeps a token of $client for $token days, the grant for $grant',
      async ({ client, token, grant }) => {
        const { refresh_token } = await signIn(client);

        const digest = (id: string) =>
          new Uint8Array(createHash('sha256').update(id).digest());
        const daysLeft = (row: { expiresAt: Date | null }) =>
          ((row.expiresAt?.getTime() ?? 0) - Date.now()) / DAY;
        const stored = await db.oidcPayload.findUniqueOrThrow({
          where: {
            model_id: { model: 'RefreshToken', id: digest(refresh_token) },
          },
        });
        const behind = await db.oidcPayload.findUniqueOrThrow({
          where: {
            model_id: { model: 'Grant', id: digest(stored.grantId ?? '') },
          },
        });
        expect(daysLeft(stored)).toBeCloseTo(token, 2);
        expect(daysLeft(behind)).toBeCloseTo(grant, 2);
      },
    );

    it('ends after 90 days without the app', async () => {
      const { refresh_token } = await signIn();

      goToDay(91);

      expect(await renew(refresh_token)).toMatchObject(ENDED);
    });

    it('goes on with every use, but ends after a year', async () => {
      const { refresh_token } = await signIn();

      const last = await renewOn([89, 178, 267, 356], refresh_token);

      goToDay(366);
      expect(await renew(last)).toMatchObject(ENDED);
    });

    it('starts a new year with every sign-in from the same browser', async () => {
      await signIn();
      goToDay(10);
      const { refresh_token } = await signIn();

      await renewOn([99, 188, 277, 366], refresh_token);
    });
  });

  describe('every sign-in of the app asks', () => {
    it('asks again after signing out', async () => {
      const { refresh_token } = await signIn();
      await revoke(refresh_token);

      const { html } = await browser.open(startSignIn(APP).page);

      expect(signInForm(html)).toBeDefined();
    });

    it.each([undefined, 'consent', 'login', 'login consent'])(
      'asks when another app uses its name, with prompt=%s',
      async (prompt) => {
        await signIn();

        const answer = await browser.open(startSignIn(APP, { prompt }).page);

        expect(answer.location).toBe('');
        expect(signInForm(answer.html)).toBeDefined();
        // Going on without signing in leads to the question again
        const [, uid] = /\/interaction\/([^/]+)\//.exec(answer.html) ?? [];
        const skipped = await browser.open(`/oidc/auth/${uid}`);
        expect(skipped.location).toBe('');
        expect(signInForm(skipped.html)).toBeDefined();
      },
    );

    it.each(['none', 'select_account'])(
      'gives another app an error, not a code, with prompt=%s',
      async (prompt) => {
        await signIn();

        const { location } = await browser.open(
          startSignIn(APP, { prompt }).page,
        );

        const answer = new URL(location).searchParams;
        expect(answer.get('error')).toMatch(/_re(quired|quest)$/);
        expect(answer.get('code')).toBeNull();
      },
    );

    it("doesn't ask twice for the tool for development", async () => {
      await signIn('fitadel-dev');

      const { location } = await browser.open(
        startSignIn('fitadel-dev', { prompt: undefined }).page,
      );

      expect(new URL(location).searchParams.get('code')).toBeTruthy();
    });

    it('lets another person sign in where the browser knows the first', async () => {
      await signIn(APP, ANNA);

      const { id_token } = await signIn(APP, BORIS);

      expect(decodeJwt(id_token)).toMatchObject({ email: BORIS });
    });
  });

  describe('a new account or a new password on the way', () => {
    const newPassword = 'purple harbour kettle';

    /** Another browser, where they read their email */
    const confirmAccount = async (email: string) =>
      new Browser(origin).visit('/verify-email', {
        token: await linkTokenFor(db, email, 'verify-email'),
      });
    const choosePassword = async (email: string) =>
      new Browser(origin).visit('/reset-password', {
        token: await linkTokenFor(db, email, 'reset-password'),
        password: newPassword,
      });

    /**
     * A sign-in is dated in whole seconds, and one from the second of the new password
     * counts as older. People need longer than that.
     */
    const aSecondLater = () =>
      new Promise((resolve) => setTimeout(resolve, 1010));

    /** Back to the page where they enter both, as its links do; what the app gets then */
    async function goOn(pages: string, email: string, password: string) {
      await aSecondLater();
      const { html } = await browser.open(pages);
      const { location } = await browser.open(signInForm(html) ?? '', {
        email,
        password,
      });
      return location && new URL(location).searchParams.get('code');
    }

    it('goes on with the sign-in after creating an account', async () => {
      const email = 'carla@fitadel.local';
      const { html } = await browser.open(startSignIn(APP).page);
      const pages = pagesOf(html);

      const sent = await browser.open(`${pages}/register`, { email, password });
      expect(sent.html).toContain('Check your email');
      expect(await confirmAccount(email)).toMatchObject({ status: 200 });

      expect(await goOn(pages, email, password)).toBeTruthy();
    });

    it.each([
      { which: 'a browser that is signed in', email: 'dora@fitadel.local' },
      { which: 'a new browser', email: 'emil@fitadel.local' },
    ])(
      'goes on after a forgotten password, in $which',
      async ({ which, email }) => {
        await createAccount(email);
        if (which.includes('signed in')) await signIn(APP, email);
        const { html } = await browser.open(startSignIn(APP).page);
        const pages = pagesOf(html);

        const sent = await browser.open(`${pages}/forgot`, { email });
        expect(sent.html).toContain('Check your email');
        expect(await choosePassword(email)).toMatchObject({ status: 200 });

        expect(await goOn(pages, email, newPassword)).toBeTruthy();
      },
    );

    it.each([
      { way: 'the old password', email: 'fred@fitadel.local' },
      { way: 'Google', email: 'greta@fitadel.local' },
    ])(
      "doesn't count a sign-in with $way from before the new password",
      async ({ way, email }) => {
        const { id } = await createAccount(email);
        const { html } = await browser.open(startSignIn(APP).page);
        const pages = pagesOf(html);
        // Somebody who got in this way waits with the last step
        if (way === 'Google') {
          await backFromGoogle(pages, { outcome: 'signed_in', accountId: id });
        }
        const last =
          way === 'Google'
            ? await browser.visit(`${pages}/google`)
            : await browser.visit(`${pages}/login`, { email, password });
        expect(last.location).toContain('/oidc/auth/');
        await service.get(PasswordResetService).request(email, 'en');
        expect(await choosePassword(email)).toMatchObject({ status: 200 });

        await aSecondLater();
        const answer = await browser.open(last.location);

        expect(answer.location).toBe('');
        expect(signInForm(answer.html)).toBeDefined();
      },
    );

    it('goes on after signing in with Google', async () => {
      const { id } = await createAccount('ida@fitadel.local');
      const { html } = await browser.open(startSignIn(APP).page);
      await backFromGoogle(pagesOf(html), {
        outcome: 'signed_in',
        accountId: id,
      });

      const { location } = await browser.open(`${pagesOf(html)}/google`);

      expect(new URL(location).searchParams.get('code')).toBeTruthy();
    });

    it("doesn't count one that was at Google when the password changed", async () => {
      const email = 'jonas@fitadel.local';
      const { id } = await createAccount(email);
      const { html } = await browser.open(startSignIn(APP).page);
      await backFromGoogle(pagesOf(html), {
        outcome: 'signed_in',
        accountId: id,
      });
      await service.get(PasswordResetService).request(email, 'en');
      expect(await choosePassword(email)).toMatchObject({ status: 200 });

      await aSecondLater();
      const answer = await browser.open(`${pagesOf(html)}/google`);

      expect(answer.location).toBe('');
      expect(signInForm(answer.html)).toBeDefined();
    });

    it("doesn't count one whose password was checked just before", async () => {
      const email = 'hugo@fitadel.local';
      await createAccount(email);
      const { html } = await browser.open(startSignIn(APP).page);
      await service.get(PasswordResetService).request(email, 'en');
      // The new password comes between the check of the old one and the answer
      jest
        .spyOn(service.get(PasswordPolicy), 'isBreached')
        .mockImplementationOnce(async () => {
          expect(await choosePassword(email)).toMatchObject({ status: 200 });
          await aSecondLater();
          return false;
        });

      const answer = await browser.open(signInForm(html) ?? '', {
        email,
        password,
      });

      expect(answer.location).toBe('');
      expect(signInForm(answer.html)).toBeDefined();
    });
  });

  it('comes back with an empty and hidden password after a wrong one', async () => {
    const { html } = await browser.open(startSignIn(APP).page);

    const answer = await browser.open(signInForm(html) ?? '', {
      email: ANNA,
      password: 'wrong password',
    });

    expect(answer.html).toContain('That email and password don');
    const [field] = /<input [^>]*id="password"[^>]*>/.exec(answer.html) ?? [];
    expect(field).toContain('type="password"');
    expect(field).not.toContain('value=');
  });

  describe('the language of the pages', () => {
    /** The language a page says it is in, for screen readers, and its title */
    const headingOf = (html: string) => [
      /<html lang="(\w+)">/.exec(html)?.[1],
      /<h1>([^<]*)<\/h1>/.exec(html)?.[1],
    ];

    /** The sign-in page that the app opens in this browser, and where its pages are */
    async function openIn(languages: string, ui_locales?: string) {
      browser = new Browser(origin, {}, languages);
      const { html } = await browser.open(
        startSignIn(APP, { ui_locales }).page,
      );
      return { html, pages: pagesOf(html) };
    }

    it("is the app's on every page, not the phone's", async () => {
      const form = { email: 'katja@fitadel.local', password };
      const { html, pages } = await openIn('en', 'ru');

      expect(headingOf(html)).toEqual(['ru', 'Вход']);
      const { html: register } = await browser.open(`${pages}/register`);
      expect(headingOf(register)).toEqual(['ru', 'Создайте аккаунт']);
      const { html: registered } = await browser.open(
        `${pages}/register`,
        form,
      );
      expect(headingOf(registered)).toEqual(['ru', 'Проверьте почту']);
      const { html: forgot } = await browser.open(`${pages}/forgot`);
      expect(headingOf(forgot)).toEqual(['ru', 'Сброс пароля']);
      const { html: sent } = await browser.open(`${pages}/forgot`, form);
      expect(headingOf(sent)).toEqual(['ru', 'Проверьте почту']);
    });

    it.each<{
      mistake: string;
      page: string;
      form: Record<string, string>;
      title: string;
      says: string;
    }>([
      {
        mistake: 'a wrong password',
        page: 'login',
        form: { email: ANNA, password: 'wrong password' },
        title: 'Вход',
        says: 'Неверная почта или пароль.',
      },
      {
        mistake: 'a sign-in without a password',
        page: 'login',
        form: { email: ANNA },
        title: 'Вход',
        says: 'Введите адрес почты и пароль.',
      },
      {
        mistake: 'a new account without an address',
        page: 'register',
        form: { password },
        title: 'Создайте аккаунт',
        says: 'Проверьте адрес почты и пароль.',
      },
      {
        mistake: 'a new account with a short password',
        page: 'register',
        form: { email: 'katja@fitadel.local', password: 'short' },
        title: 'Создайте аккаунт',
        says: 'Нужно не меньше',
      },
      {
        mistake: 'a forgotten password without an address',
        page: 'forgot',
        form: {},
        title: 'Сброс пароля',
        says: 'Проверьте адрес почты.',
      },
    ])('stays the same after $mistake', async ({ page, form, title, says }) => {
      const { pages } = await openIn('en', 'ru');

      const { html } = await browser.open(`${pages}/${page}`, form);

      expect(headingOf(html)).toEqual(['ru', title]);
      expect(html).toContain(says);
    });

    it.each([
      { outcome: 'link_required', title: 'Подключите Google' },
      { outcome: 'email_unverified', title: 'Вход' },
      { outcome: 'failed', title: 'Вход' },
    ])(
      'stays the same on the way back from Google, with $outcome',
      async ({ outcome, title }) => {
        const { pages } = await openIn('en', 'ru');
        const { id } = await db.account.findUniqueOrThrow({
          where: { email: ANNA },
        });
        await backFromGoogle(pages, {
          outcome,
          // Only the question to connect Google is about an account
          ...(outcome === 'link_required' && {
            accountId: id,
            issuer: 'https://accounts.google.com',
            subject: '4000004',
          }),
        });

        const { html } = await browser.open(`${pages}/google`);

        expect(headingOf(html)).toEqual(['ru', title]);
      },
    );

    it('says how long to wait after too many attempts', async () => {
      const { pages } = await openIn('en', 'ru');
      jest
        .spyOn(service.get(RateLimiter), 'attempt')
        .mockResolvedValueOnce({ allowed: false, retryAfterSeconds: 90 });

      const answer = await browser.open(`${pages}/login`, {
        email: ANNA,
        password,
      });

      expect(answer.status).toBe(429);
      expect(answer.html).toContain('Попробуйте ещё раз через 2 минуты.');
    });

    it('is known to the error page for an app that nobody knows', async () => {
      browser = new Browser(origin, {}, 'en');

      const answer = await browser.open(
        startSignIn(APP, { client_id: 'unknown', ui_locales: 'ru' }).page,
      );

      expect(answer.status).toBe(400);
      expect(headingOf(answer.html)).toEqual(['ru', 'Что-то пошло не так']);
      // The technical line stays English, and tells a screen reader so
      expect(answer.html).toMatch(/<p [^>]*lang="en"[^>]*>invalid_client/);
    });

    it('is known to the question before signing out', async () => {
      browser = new Browser(origin, {}, 'en');
      await signIn('fitadel-dev');

      const { html } = await browser.open('/oidc/session/end?ui_locales=ru');

      expect(headingOf(html)).toEqual(['ru', 'Выйти?']);
    });

    it.each([
      { languages: 'pl, en;q=0.5, ru;q=0.8', heading: ['ru', 'Вход'] },
      { languages: 'pl', heading: ['en', 'Sign in'] },
    ])(
      "is the browser's when the app says none, with $languages",
      async ({ languages, heading }) => {
        const { html } = await openIn(languages);

        expect(headingOf(html)).toEqual(heading);
      },
    );

    it("is the browser's when the sign-in is over", async () => {
      const { pages } = await openIn('ru', 'en');
      await db.oidcPayload.updateMany({
        where: { model: 'Interaction' },
        data: { expiresAt: new Date(Date.now() - 1000) },
      });

      const answer = await browser.open(`${pages}/login`, {
        email: ANNA,
        password,
      });

      expect(answer.status).toBe(400);
      expect(headingOf(answer.html)).toEqual(['ru', 'Что-то пошло не так']);
      expect(answer.html).toContain('начните заново');
    });

    it("is the browser's when somebody comes from Google without a sign-in", async () => {
      const { status, html } = await new Browser(origin, {}, 'ru').visit(
        '/interaction/google/callback',
      );

      expect(status).toBe(404);
      expect(headingOf(html)).toEqual(['ru', 'Что-то пошло не так']);
    });

    describe('goes on in the emails', () => {
      const newestSubject = async (email: string) => {
        const { subject } = await db.emailOutbox.findFirstOrThrow({
          where: { recipient: email },
          orderBy: { createdAt: 'desc' },
        });
        return subject;
      };

      /** Opens a link on another device, sends the form there, and says what both pages are */
      async function follow(
        link: URL,
        languages: string,
        form: Record<string, string> = {},
      ) {
        const device = new Browser(origin, {}, languages);
        // Without its fragment, like every browser
        const page = await device.visit(link.pathname + link.search);
        const [, action] = / action="([^"]*)"/.exec(page.html) ?? [];
        const answer = await device.visit(action ?? '', {
          token: tokenOf(link),
          ...form,
        });
        return [headingOf(page.html), headingOf(answer.html)];
      }

      it('for a new account, and on a computer in another language', async () => {
        const email = 'lena@fitadel.local';
        const { pages } = await openIn('en', 'ru');

        await browser.open(`${pages}/register`, { email, password });

        expect(await newestSubject(email)).toBe(
          'Подтвердите почту для Fitadel',
        );
        const link = await linkFor(db, email, 'verify-email');
        // Nothing else: everyone on the way can read the query
        expect(link.search).toBe('?lang=ru');
        expect(await follow(link, 'en')).toEqual([
          ['ru', 'Подтвердите почту'],
          ['ru', 'Почта подтверждена'],
        ]);
      });

      it.each([
        {
          app: 'en',
          phone: 'ru',
          email: 'maria@fitadel.local',
          asked: 'Reset your Fitadel password',
          pages: ['Choose a new password', 'Password changed'],
          changed: 'Your Fitadel password was changed',
        },
        {
          app: 'ru',
          phone: 'en',
          email: 'nora@fitadel.local',
          asked: 'Сброс пароля Fitadel',
          pages: ['Придумайте новый пароль', 'Пароль изменён'],
          changed: 'Пароль Fitadel изменён',
        },
      ])(
        'for a forgotten password, with the app in $app and the phone in $phone',
        async ({ app, phone, email, asked, pages: titles, changed }) => {
          await createAccount(email);
          const { pages } = await openIn(phone, app);

          await browser.open(`${pages}/forgot`, { email });

          expect(await newestSubject(email)).toBe(asked);
          const link = await linkFor(db, email, 'reset-password');
          expect(link.search).toBe(`?lang=${app}`);
          expect(
            await follow(link, phone, { password: 'purple harbour kettle' }),
          ).toEqual(titles.map((title) => [app, title]));
          expect(await newestSubject(email)).toBe(changed);
        },
      );

      it('for an address that has an account, which only the inbox learns', async () => {
        const { pages } = await openIn('en', 'ru');
        const register = async (email: string) => {
          const page = await browser.open(`${pages}/register`, {
            email,
            password,
          });
          return { ...page, html: page.html.replace(email, '') };
        };

        const taken = await register(ANNA);

        expect(headingOf(taken.html)).toEqual(['ru', 'Проверьте почту']);
        expect(taken).toEqual(await register('olga@fitadel.local'));
        expect(await newestSubject(ANNA)).toBe(
          'У вас уже есть аккаунт Fitadel',
        );
      });

      it('for a password that has appeared in a data breach', async () => {
        const { pages } = await openIn('en', 'ru');
        jest
          .spyOn(service.get(PasswordPolicy), 'isBreached')
          .mockResolvedValueOnce(true);

        const { html } = await browser.open(`${pages}/login`, {
          email: ANNA,
          password,
        });

        expect(headingOf(html)).toEqual(['ru', 'Придумайте новый пароль']);
        expect(await newestSubject(ANNA)).toBe('Сброс пароля Fitadel');
      });

      it.each(['/verify-email', '/reset-password'])(
        'to %s, also when the link no longer works',
        async (page) => {
          const { status, html } = await new Browser(origin, {}, 'en').visit(
            `${page}?lang=ru`,
            { token: 'x'.repeat(43), password },
          );

          expect(status).toBe(400);
          expect(headingOf(html)).toEqual([
            'ru',
            'Эта ссылка больше не работает',
          ]);
        },
      );

      it('to a new password that is refused', async () => {
        await service.get(PasswordResetService).request(BORIS, 'ru');
        const link = await linkFor(db, BORIS, 'reset-password');

        const choose = ['ru', 'Придумайте новый пароль'];
        expect(await follow(link, 'en', { password: 'short' })).toEqual([
          choose,
          choose,
        ]);
      });

      it.each([
        { page: '/verify-email', title: 'Подтвердите почту' },
        { page: '/reset-password', title: 'Придумайте новый пароль' },
      ])(
        "but is the browser's at $page behind an older link, which says none",
        async ({ page, title }) => {
          const { html } = await new Browser(origin, {}, 'ru').visit(page);

          expect(headingOf(html)).toEqual(['ru', title]);
        },
      );
    });
  });

  describe('signing out', () => {
    it('ends the sign-in when a client revokes its token', async () => {
      const { refresh_token } = await signIn();

      expect((await revoke(refresh_token)).status).toBe(200);

      expect(await renew(refresh_token)).toMatchObject(ENDED);
    });

    it('ends it too with a token that was renewed a moment ago', async () => {
      const { refresh_token } = await signIn();
      const { body } = await renew(refresh_token);

      await revoke(refresh_token);

      expect(await renew(body.refresh_token)).toMatchObject(ENDED);
    });

    it("doesn't revoke another client's token", async () => {
      const { refresh_token } = await signIn();

      // The answer is the same as for a token that doesn't exist
      expect(await revoke(refresh_token, 'fitadel-dev')).toEqual(
        await revoke('no-such-token', 'fitadel-dev'),
      );

      expect((await renew(refresh_token)).status).toBe(200);
    });
  });

  describe('the log', () => {
    const INFO = 30;
    const WARN = 40;
    type Line = Record<string, unknown> & {
      res?: { statusCode: number; headers: Record<string, string> };
    };
    const lines = () => log.map((line) => JSON.parse(line) as Line);
    const fromProvider = () =>
      lines().filter(({ context }) => context === 'OpenIdProvider');

    it('holds no password, code or token of a sign-in', async () => {
      const { code, verifier, ...first } = await signIn();
      const { body: second } = await renew(first.refresh_token);
      await revoke(second.refresh_token);

      const text = log.join('');
      expect(text).toContain('/login');
      for (const secret of [
        password,
        code,
        verifier,
        first.id_token,
        first.access_token,
        first.refresh_token,
        second.id_token,
        second.access_token,
        second.refresh_token,
      ]) {
        expect(secret).toBeTruthy();
        expect(text).not.toContain(secret);
      }
    });

    it("doesn't say where an answer sends the browser", async () => {
      await signIn();

      const redirects = lines().filter(({ res }) => res?.statusCode === 303);
      expect(redirects).not.toHaveLength(0);
      for (const { res } of redirects) {
        expect(res?.headers.location).toBe('[redacted]');
      }
    });

    it('takes note of a sign-out', async () => {
      const { refresh_token } = await signIn();
      log.length = 0;

      await revoke(refresh_token);

      expect(fromProvider()).toEqual([
        expect.objectContaining({
          level: INFO,
          msg: 'Signed out',
          client: APP,
          grantId: expect.any(String),
        }),
      ]);
    });

    it('warns of a token that was used twice', async () => {
      const { refresh_token } = await signIn();
      await renew(refresh_token);
      log.length = 0;

      await renew(refresh_token);

      expect(fromProvider()).toEqual([
        expect.objectContaining({
          level: WARN,
          msg: 'Grant revoked',
          client: APP,
        }),
        expect.objectContaining({
          level: WARN,
          detail: 'refresh token already used',
          client: APP,
        }),
      ]);
    });
  });
});
