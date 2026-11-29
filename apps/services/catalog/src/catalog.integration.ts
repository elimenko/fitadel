/**
 * Integration tests against a real, throwaway Postgres (Testcontainers).
 * Each run provisions the database with tools/db and applies the migrations, exactly
 * as a fresh environment would. Run with `nx run catalog:integration` (needs Docker).
 */
import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import {
  PostgreSqlContainer,
  type StartedPostgreSqlContainer,
} from '@testcontainers/postgresql';
import { execFileSync, spawn } from 'node:child_process';
import { randomBytes, randomUUID } from 'node:crypto';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer as createHttpServer } from 'node:http';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';
import {
  type Food as GrpcFood,
  type FoodServiceGrpcClient,
  NutrientBasis,
  catalogGrpcOptions,
  createFoodServiceClient,
} from '@fitadel/catalog-grpc';
import { FoodLogged } from '@fitadel/diary-events';
import { Consumer } from '@platformatic/kafka';
import { FoodLoggedConsumer } from './events/food-logged.consumer';
import { PrismaService } from './prisma/prisma.service';
import { TestKafka } from '@fitadel/diary-events/testing';
import { type ServiceError, Metadata, status } from '@grpc/grpc-js';
import { generateKeyPair } from 'jose';
import { Client, Pool } from 'pg';
import type { BarcodeLookupDto, Food, SearchResultDto } from './food/food.dto';
import {
  FakeIdentity,
  routesOpenWithoutToken,
} from '@fitadel/shared-auth/testing';
import { configureHttp, type ProblemDetails } from '@fitadel/shared-http';
import { recordTelemetry } from '@fitadel/shared-telemetry/testing';
import { SpanKind } from '@opentelemetry/api';
import { importOffDump } from './import/off-import';
import { WHEY_BARCODE, wheyProtein } from './off/off-api-product.fixture';

// Spans and metrics the service makes itself; before AppModule creates its meters
const telemetry = recordTelemetry();

const workspaceRoot = join(__dirname, '../../../..');
/** The gRPC contract's .proto files, as the build copies them */
const PROTO_DIR = join(workspaceRoot, 'libs/catalog/grpc/proto');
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
let urls: { migrator: string; app: string };

/** Runs the Prisma CLI as catalog_migrator; throws on a non-zero exit code. */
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

beforeAll(async () => {
  container = await new PostgreSqlContainer(postgresImage())
    .withEnvironment({
      CATALOG_MIGRATOR_PASSWORD: passwords.migrator,
      CATALOG_APP_PASSWORD: passwords.app,
      CATALOG_READER_PASSWORD: passwords.reader,
    })
    // An empty volume runs these on first start, like a fresh local or cloud setup
    .withCopyFilesToContainer(
      ['catalog.sh', 'catalog.psql'].map((file) => ({
        source: join(workspaceRoot, 'tools/db', file),
        target: `/docker-entrypoint-initdb.d/${file}`,
      })),
    )
    .start();

  const server = `${container.getHost()}:${container.getPort()}`;
  urls = {
    migrator: `postgresql://catalog_migrator:${passwords.migrator}@${server}/catalog`,
    app: `postgresql://catalog_app:${passwords.app}@${server}/catalog`,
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
    const client = new Client({ connectionString: urls.app });
    await client.connect();
    try {
      await expect(client.query('DROP TABLE food')).rejects.toThrow(
        /must be owner/,
      );
      // TRUNCATE is granted for the import's staging table only
      await expect(client.query('TRUNCATE food')).rejects.toThrow(
        /permission denied/,
      );
    } finally {
      await client.end();
    }
  });
});

describe('Open Food Facts import', () => {
  const dir = mkdtempSync(join(tmpdir(), 'off-dump-'));
  let pool: Pool;

  /** Writes a gzipped JSONL dump like the real one, with only the fields we read */
  function dump(name: string, products: object[]): string {
    const file = join(dir, name);
    const lines = products.map((product) => JSON.stringify(product)).join('\n');
    writeFileSync(file, gzipSync(lines));
    return file;
  }

  const nutrition = (kcal: number, per = '100g') => ({
    aggregated_set: {
      per,
      nutrients: {
        'energy-kcal': { value: kcal, unit: 'kcal', source: 'packaging' },
        proteins: { value: 18, unit: 'g', source: 'packaging' },
        fat: { value: 4, unit: 'g', source: 'packaging' },
        carbohydrates: { value: 3.5, unit: 'g', source: 'packaging' },
      },
    },
  });
  const twarog = {
    code: '5900512300108',
    countries_tags: ['en:poland'],
    lang: 'pl',
    product_name_pl: 'Twaróg półtłusty',
    serving_size: '1 porcja (50 g)',
    serving_quantity: '50',
    last_modified_t: 1770000000,
    nutrition: nutrition(133),
  };
  // Sold in Poland, but only named in French
  const boisson = {
    code: '5449000000996',
    countries_tags: ['en:poland', 'en:france'],
    lang: 'fr',
    product_name: 'Boisson gazeuse',
    last_modified_t: 1770000000,
    nutrition: {
      aggregated_set: {
        per: '100ml',
        nutrients: {
          'energy-kcal': { value: 42, unit: 'kcal', source: 'packaging' },
        },
      },
    },
  };
  const withoutNutrition = {
    code: '5901234123457',
    countries_tags: ['en:poland'],
    product_name_pl: 'Serek',
  };
  // Not tagged as sold in Poland (like Alpro or imported supplements): imported too
  const irish = {
    ...twarog,
    code: '3017620422003',
    countries_tags: ['en:ireland'],
  };

  const full = () =>
    dump('full.jsonl.gz', [twarog, boisson, withoutNutrition, irish]);
  const foods = async () =>
    (
      await pool.query<{
        source_ref: string;
        retired: boolean;
        servings: number;
      }>(
        `SELECT source_ref, retired_at IS NOT NULL AS retired,
           (SELECT count(*)::int FROM food_serving WHERE food_id = food.id) AS servings
         FROM food WHERE source = 'off' ORDER BY source_ref`,
      )
    ).rows;

  beforeAll(() => {
    pool = new Pool({ connectionString: urls.app });
  });
  afterAll(async () => {
    await pool?.end();
  });

  it('imports every clean product with nutrition data, from any country', async () => {
    const report = await importOffDump(pool, full());
    expect(report).toMatchObject({
      read: 4,
      // The product without nutrition data isn't even parsed
      parsed: 3,
      staged: 3,
      rejected: {},
      inserted: 3,
      updated: 0,
      retired: 0,
    });
    expect(await foods()).toEqual([
      { source_ref: '3017620422003', retired: false, servings: 1 },
      { source_ref: '5449000000996', retired: false, servings: 0 },
      { source_ref: '5900512300108', retired: false, servings: 1 },
    ]);
    const { rows } = await pool.query(
      "SELECT countries FROM food WHERE source_ref = '3017620422003'",
    );
    expect(rows).toEqual([{ countries: ['ireland'] }]);
    // Staging is emptied after a successful merge
    const staging = await pool.query(
      'SELECT count(*)::int AS rows FROM food_import',
    );
    expect(staging.rows).toEqual([{ rows: 0 }]);
  });

  it('finds a French-only product by text search', async () => {
    const { rows } = await pool.query(
      "SELECT source_ref FROM food WHERE f_norm('boisson') <% food_search_text(names, brand)",
    );
    expect(rows).toEqual([{ source_ref: '5449000000996' }]);
  });

  it('changes nothing when the same dump is imported again', async () => {
    expect(await importOffDump(pool, full())).toMatchObject({
      inserted: 0,
      updated: 0,
      unchanged: 3,
    });
  });

  it('refuses to retire a large share of the catalog (truncated dump)', async () => {
    const truncated = dump('truncated.jsonl.gz', [twarog]);
    await expect(importOffDump(pool, truncated)).rejects.toThrow(
      /Refusing to retire 2 of 3/,
    );
    expect((await foods()).every((food) => !food.retired)).toBe(true);
  });

  it('retires products that are gone from Open Food Facts', async () => {
    const truncated = dump('truncated.jsonl.gz', [twarog]);
    expect(
      await importOffDump(pool, truncated, { maxRetiredShare: 1 }),
    ).toMatchObject({
      retired: 2,
    });
    expect(await foods()).toContainEqual({
      source_ref: '5449000000996',
      retired: true,
      servings: 0,
    });
  });

  it('allows only one import at a time', async () => {
    const other = await pool.connect();
    try {
      await other.query(
        "SELECT pg_advisory_lock(hashtext('catalog:off-import'))",
      );
      await expect(importOffDump(pool, full())).rejects.toThrow(
        /Another import is running/,
      );
    } finally {
      await other.query(
        "SELECT pg_advisory_unlock(hashtext('catalog:off-import'))",
      );
      other.release();
    }
  });
});

/**
 * Plays the Open Food Facts API, so tests never call the real one: it knows the whey
 * protein, answers SLOW_BARCODE too late, and 404 for everything else.
 */
const SLOW_BARCODE = '4006381333931';
const fakeOff = {
  requests: [] as { code: string; userAgent?: string }[],
  server: createHttpServer((request, response) => {
    const code =
      /\/api\/v2\/product\/(\d+)\.json/.exec(request.url ?? '')?.[1] ?? '';
    fakeOff.requests.push({ code, userAgent: request.headers['user-agent'] });
    const answer = (status: number, body: object) =>
      response
        .writeHead(status, { 'Content-Type': 'application/json' })
        .end(JSON.stringify(body));
    if (code === WHEY_BARCODE) answer(200, { status: 1, product: wheyProtein });
    else if (code === SLOW_BARCODE)
      setTimeout(() => answer(200, { status: 0 }), 1500);
    else answer(404, { status: 0, status_verbose: 'product not found' });
  }),
  count: (code: string) =>
    fakeOff.requests.filter((r) => r.code === code).length,
};

let identity: FakeIdentity;

describe('service', () => {
  let app: INestApplication;
  let grpcAddress: string;
  let kafka: TestKafka;

  beforeAll(async () => {
    await new Promise<void>((resolve) =>
      fakeOff.server.listen(0, '127.0.0.1', resolve),
    );
    const { port } = fakeOff.server.address() as { port: number };
    [identity, kafka] = await Promise.all([
      FakeIdentity.start(),
      TestKafka.start(),
    ]);
    // Config is validated when AppModule is loaded, so set the env first
    process.env.EVENTS_ENABLED = 'true';
    process.env.KAFKA_BROKERS = kafka.brokers.join(',');
    process.env.DATABASE_URL = urls.app;
    process.env.OFF_API_URL = `http://127.0.0.1:${port}`;
    process.env.OFF_TIMEOUT_MS = '300';
    process.env.AUTH_ISSUER = identity.issuer;
    process.env.AUTH_AUDIENCE = identity.audience;
    process.env.AUTH_JWKS_URI = identity.jwksUri;
    const { AppModule } = await import('./app/app.module.js');
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    configureHttp(app);
    // gRPC as in main.ts, with the contract from the library's source
    grpcAddress = `127.0.0.1:${await freePort()}`;
    app.connectMicroservice(catalogGrpcOptions(grpcAddress, PROTO_DIR));
    await app.startAllMicroservices();
    await app.listen(0);
  });

  afterAll(async () => {
    await app?.close();
    await new Promise((resolve) => fakeOff.server.close(resolve));
    await identity?.stop();
    await kafka?.stop();
  });

  it('is ready with a real database', async () => {
    const response = await fetch(`${await app.getUrl()}/health/ready`);
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({
      info: { database: { status: 'up' } },
    });
  });

  it('answers errors with RFC 9457 problem details', async () => {
    const response = await fetch(`${await app.getUrl()}/v1/unknown`);
    expect(response.status).toBe(404);
    expect(response.headers.get('content-type')).toMatch(
      /^application\/problem\+json/,
    );
    expect(await response.json()).toMatchObject({
      type: 'about:blank',
      title: 'Not Found',
      status: 404,
      instance: '/v1/unknown',
    });
  });

  it('refuses requests without a token on every route except the public ones', async () => {
    // Routes marked @Public(). A new one also needs an entry in the gateway's public
    // list (tools/gateway/envoy.yaml), or clients still get 401 there.
    expect(await routesOpenWithoutToken(app)).toEqual([
      'GET /health/live',
      'GET /health/ready',
      'GET /v1/foods',
      'GET /v1/foods/:id',
      'GET /v1/foods/barcode/:code',
    ]);
  });

  // Uses the foods the import tests left behind: Twaróg (active), Boisson (retired)
  describe('GET /v1/foods/barcode/:code', () => {
    const get = async (code: string, language?: string) => {
      const response = await fetch(
        `${await app.getUrl()}/v1/foods/barcode/${code}`,
        {
          headers: language ? { 'Accept-Language': language } : {},
        },
      );
      // Either a lookup (200) or problem details (4xx); the assertions check which
      const body = (await response.json()) as BarcodeLookupDto & ProblemDetails;
      return { response, body };
    };

    it('finds a food by its printed barcode, with a display-name fallback', async () => {
      const { response, body } = await get('5900512300108', 'ru-RU,ru;q=0.9');
      expect(response.status).toBe(200);
      expect(response.headers.get('vary')).toMatch(/Accept-Language/i);
      expect(body).toMatchObject({
        food: {
          source: 'off',
          barcode: '05900512300108',
          // No Russian name: falls back to Polish
          name: 'Twaróg półtłusty',
          names: { pl: 'Twaróg półtłusty' },
          basis: 'g',
          per100: { kcal: 133, protein: 18, fat: 4, carbs: 3.5, fiber: null },
          servings: [{ label: '1 porcja (50 g)', amount: 50 }],
          countries: ['poland'],
        },
        alternatives: [],
      });
    });

    it('prefers a community food and offers the import as an alternative', async () => {
      const client = new Client({ connectionString: urls.app });
      await client.connect();
      try {
        await client.query(
          `INSERT INTO food (source, barcode, names, kcal, updated_at)
           VALUES ('user', '05900512300108', '{"pl": "Twaróg", "ru": "Творог"}', 130, now())`,
        );
        const { body } = await get('5900512300108', 'ru');
        expect(body.food).toMatchObject({ source: 'user', name: 'Творог' });
        expect(body.alternatives).toMatchObject([
          { source: 'off', sourceRef: '5900512300108' },
        ]);
      } finally {
        await client.query("DELETE FROM food WHERE source = 'user'");
        await client.end();
      }
    });

    it("doesn't return retired foods", async () => {
      expect((await get('5449000000996')).response.status).toBe(404);
    });

    it('explains a mistyped barcode (check digit mismatch)', async () => {
      const { response, body } = await get('590012005947');
      expect(response.status).toBe(400);
      expect(body.detail).toMatch(/check digit/);
    });

    it('names the invalid field when the input is not a barcode', async () => {
      const { response, body } = await get('abc');
      expect(response.status).toBe(400);
      expect(body.errors).toEqual([
        { path: 'code', message: 'A barcode has 8 to 14 digits' },
      ]);
    });

    describe('live lookup in Open Food Facts (a fake server)', () => {
      it('fetches a barcode the catalog lacks, stores it, and asks only once', async () => {
        const first = await get(WHEY_BARCODE, 'en');
        expect(first.response.status).toBe(200);
        expect(first.body.food).toMatchObject({
          source: 'off',
          name: '100% WHEY PROTEIN DOUBLE RICH CHOCOLATE',
          per100: { kcal: 374, protein: 76, fiber: null },
          servings: [{ label: '1 serving (31 g)', amount: 31 }],
        });
        // The agreed identification, sent to Open Food Facts
        expect(fakeOff.requests.at(-1)?.userAgent).toBe(
          'Fitadel/0.1 (+https://github.com/elimenko/fitadel)',
        );

        // Stored: the next scan is a normal database hit
        expect((await get(WHEY_BARCODE)).response.status).toBe(200);
        expect(fakeOff.count(WHEY_BARCODE)).toBe(1);
      });

      it('remembers a barcode Open Food Facts does not know', async () => {
        const unknown = '96385074';
        expect((await get(unknown)).response.status).toBe(404);
        expect((await get(unknown)).response.status).toBe(404);
        expect(fakeOff.count(unknown)).toBe(1);
      });

      it('answers quickly when Open Food Facts is slow, and asks again later', async () => {
        const started = Date.now();
        expect((await get(SLOW_BARCODE)).response.status).toBe(404);
        // Timeout is 300 ms; the fake would answer after 1500 ms
        expect(Date.now() - started).toBeLessThan(1000);
        // A timeout says nothing about the product, so it isn't remembered
        await get(SLOW_BARCODE);
        expect(fakeOff.count(SLOW_BARCODE)).toBe(2);
      });

      it('keeps live-fetched foods when an export without them is imported', async () => {
        const pool = new Pool({ connectionString: urls.app });
        try {
          const file = join(
            mkdtempSync(join(tmpdir(), 'off-dump-')),
            'dump.jsonl.gz',
          );
          writeFileSync(
            file,
            gzipSync(
              JSON.stringify({
                code: '5900512300108',
                countries_tags: ['en:poland'],
                lang: 'pl',
                product_name_pl: 'Twaróg półtłusty',
                last_modified_t: 1770000000,
                nutrition: {
                  aggregated_set: {
                    per: '100g',
                    nutrients: {
                      'energy-kcal': {
                        value: 133,
                        unit: 'kcal',
                        source: 'packaging',
                      },
                    },
                  },
                },
              }),
            ),
          );
          await importOffDump(pool, file);
          const { rows } = await pool.query(
            'SELECT from_dump, retired_at FROM food WHERE source_ref = $1',
            [WHEY_BARCODE],
          );
          expect(rows).toEqual([{ from_dump: false, retired_at: null }]);
        } finally {
          await pool.end();
        }
      });
    });
  });

  describe('custom foods', () => {
    const BOB = '0192f8a4-6a3e-7c00-8f00-00000000b0b0';
    const ALICE = '0192f8a4-6a3e-7c00-8f00-0000000a11ce';
    const CAROL = '0192f8a4-6a3e-7c00-8f00-00000000ca01';
    const as = async (user: string, contributor = false) => ({
      Authorization: `Bearer ${await identity.token(user, {
        roles: contributor ? ['contributor'] : [],
      })}`,
    });
    const call = async (
      method: string,
      path: string,
      headers: Record<string, string> | Promise<Record<string, string>> = {},
      body?: object,
    ) => {
      const response = await fetch(`${await app.getUrl()}${path}`, {
        method,
        headers: { 'Content-Type': 'application/json', ...(await headers) },
        body: body ? JSON.stringify(body) : undefined,
      });
      const text = await response.text();
      return {
        response,
        body: (text ? JSON.parse(text) : null) as Food &
          BarcodeLookupDto &
          SearchResultDto &
          ProblemDetails,
      };
    };
    // A barcode none of the other tests use
    const BARCODE = '5012345678900';
    const serek = (overrides: object = {}) => ({
      names: { pl: 'Serek domowy Bob', ru: 'Творожок Боба' },
      barcode: BARCODE,
      per100: { kcal: 98, protein: 11, fat: 4, carbs: 3 },
      servings: [{ label: '1 kubek (150 g)', amount: 150 }],
      ...overrides,
    });
    let bobsFood: string;
    let alicesFood: string;

    it('requires a user to add a food', async () => {
      const { response } = await call('POST', '/v1/foods', {}, serek());
      expect(response.status).toBe(401);
      expect(response.headers.get('www-authenticate')).toBe('Bearer');
    });

    it('lets anyone search, without a token', async () => {
      const { response } = await call('GET', '/v1/foods?q=serek');
      expect(response.status).toBe(200);
    });

    it('refuses a token signed by a key that is not identity’s', async () => {
      const { privateKey } = await generateKeyPair('ES256');
      const forged = await identity.token(BOB, {
        roles: ['contributor'],
        key: privateKey,
      });

      // Refused even where no token is needed: a broken token is never "anonymous"
      for (const [method, path] of [
        ['POST', '/v1/foods'],
        ['GET', '/v1/foods?q=serek'],
      ]) {
        const { response, body } = await call(
          method,
          path,
          { Authorization: `Bearer ${forged}` },
          method === 'POST' ? serek() : undefined,
        );
        expect(response.status).toBe(401);
        expect(response.headers.get('www-authenticate')).toBe(
          'Bearer error="invalid_token", error_description="Invalid access token"',
        );
        expect(body.detail).toBe('Invalid access token');
      }
    });

    it('refuses a real token issued for another API', async () => {
      const forOtherApi = await identity.token(BOB, {
        audience: 'https://api.other.example',
      });
      const { response } = await call(
        'POST',
        '/v1/foods',
        { Authorization: `Bearer ${forOtherApi}` },
        serek(),
      );
      expect(response.status).toBe(401);
    });

    it('says when a token expired, so the client refreshes', async () => {
      const expired = await identity.token(BOB, {
        expiresAt: Math.floor(Date.now() / 1000) - 60,
      });
      const { response } = await call('GET', '/v1/foods?q=serek', {
        Authorization: `Bearer ${expired}`,
      });
      expect(response.status).toBe(401);
      expect(response.headers.get('www-authenticate')).toContain(
        'The access token expired',
      );
    });

    it('lets only contributors add public foods', async () => {
      const { response, body } = await call(
        'POST',
        '/v1/foods',
        as(BOB),
        serek({ visibility: 'public' }),
      );
      expect(response.status).toBe(403);
      expect(body.detail).toMatch(/contributors/);
    });

    it('adds a private food and points to it', async () => {
      const { response, body } = await call(
        'POST',
        '/v1/foods',
        as(BOB),
        serek(),
      );
      expect(response.status).toBe(201);
      expect(response.headers.get('location')).toBe(`/v1/foods/${body.id}`);
      expect(body).toMatchObject({
        source: 'user',
        visibility: 'private',
        mine: true,
        barcode: '05012345678900',
        per100: { kcal: 98, protein: 11, sugars: null },
        servings: [{ label: '1 kubek (150 g)', amount: 150 }],
      });
      bobsFood = body.id;
    });

    it('shows a private food only to its owner', async () => {
      const path = `/v1/foods/${bobsFood}`;
      expect((await call('GET', path, as(BOB))).response.status).toBe(200);
      expect((await call('GET', path, as(ALICE))).response.status).toBe(404);
      expect((await call('GET', path)).response.status).toBe(404);
    });

    it('rejects implausible values like the import does', async () => {
      const { response, body } = await call(
        'POST',
        '/v1/foods',
        as(BOB),
        serek({
          barcode: null,
          per100: { kcal: 400, protein: 60, fat: 30, carbs: 30 },
        }),
      );
      expect(response.status).toBe(400);
      expect(body.errors?.[0]?.path).toBe('per100');
    });

    it('answers 409 with the existing food for a second private one', async () => {
      const { response, body } = await call(
        'POST',
        '/v1/foods',
        as(BOB),
        serek(),
      );
      expect(response.status).toBe(409);
      expect(body.existingFoodId).toBe(bobsFood);
    });

    it('lets exactly one of two simultaneous public foods win (unique index)', async () => {
      const racers = await Promise.all(
        [ALICE, CAROL].map((user) =>
          call(
            'POST',
            '/v1/foods',
            as(user, true),
            serek({ names: { pl: 'Serek wspólny' }, visibility: 'public' }),
          ),
        ),
      );
      const statuses = racers.map(({ response }) => response.status).sort();
      expect(statuses).toEqual([201, 409]);
      const winner = racers.find(({ response }) => response.status === 201);
      const loser = racers.find(({ response }) => response.status === 409);
      expect(loser?.body.existingFoodId).toBe(winner?.body.id);
      alicesFood = winner?.body.id ?? '';
    });

    it('ranks your own copy first in barcode lookup', async () => {
      const bob = await call('GET', `/v1/foods/barcode/${BARCODE}`, as(BOB));
      expect(bob.body.food).toMatchObject({ id: bobsFood, mine: true });
      expect(bob.body.alternatives.map((food) => food.id)).toEqual([
        alicesFood,
      ]);
      // Others don't see Bob's private food at all
      const anonymous = await call('GET', `/v1/foods/barcode/${BARCODE}`);
      expect(anonymous.body.food.id).toBe(alicesFood);
      expect(anonymous.body.alternatives).toEqual([]);
    });

    it("finds your private foods in search, and nobody else's", async () => {
      const path = '/v1/foods?q=serek%20domowy%20bob';
      const bob = await call('GET', path, as(BOB));
      expect(bob.body.items[0]).toMatchObject({ id: bobsFood, mine: true });
      const alice = await call('GET', path, as(ALICE));
      expect(alice.body.items.map((food) => food.id)).not.toContain(bobsFood);
    });

    it('lets only the creator change a food', async () => {
      const change = serek({ per100: { kcal: 101 } });
      // Visible to Bob but not his: 403 with a hint to copy it
      const forbidden = await call(
        'PUT',
        `/v1/foods/${alicesFood}`,
        as(BOB),
        change,
      );
      expect(forbidden.response.status).toBe(403);
      expect(forbidden.body.detail).toMatch(/copy/);
      const changed = await call(
        'PUT',
        `/v1/foods/${bobsFood}`,
        as(BOB),
        change,
      );
      expect(changed.response.status).toBe(200);
      expect(changed.body.per100.kcal).toBe(101);
      // Making it public still needs the contributor role
      const publish = await call(
        'PUT',
        `/v1/foods/${bobsFood}`,
        as(BOB),
        serek({ visibility: 'public' }),
      );
      expect(publish.response.status).toBe(403);
    });

    it('creates a personal copy of an imported food', async () => {
      const imported = await call('GET', '/v1/foods/barcode/5900512300108');
      const original = imported.body.food;
      const { response, body } = await call(
        'POST',
        '/v1/foods',
        as(BOB),
        serek({
          names: original.names,
          barcode: '5900512300108',
          basedOnId: original.id,
          per100: { kcal: 120 },
        }),
      );
      expect(response.status).toBe(201);
      expect(body).toMatchObject({ basedOnId: original.id, mine: true });
      // Bob now gets his version first; the import stays an alternative
      const lookup = await call(
        'GET',
        '/v1/foods/barcode/5900512300108',
        as(BOB),
      );
      expect(lookup.body.food.id).toBe(body.id);
      expect(lookup.body.alternatives.map((food) => food.id)).toContain(
        original.id,
      );
    });

    it("can't change an imported food", async () => {
      const imported = await call('GET', '/v1/foods/barcode/5900512300108');
      const { response } = await call(
        'DELETE',
        `/v1/foods/${imported.body.food.id}`,
        as(ALICE, true),
      );
      expect(response.status).toBe(403);
    });

    it('retires instead of deleting', async () => {
      const path = `/v1/foods/${bobsFood}`;
      expect((await call('DELETE', path, as(BOB))).response.status).toBe(204);
      // Still readable by id (diary entries refer to it), but no longer offered
      expect((await call('GET', path, as(BOB))).body.retired).toBe(true);
      const lookup = await call('GET', `/v1/foods/barcode/${BARCODE}`, as(BOB));
      expect(lookup.body.food.id).toBe(alicesFood);
    });
  });

  // A real gRPC client, as another service would use (ADR-0011)
  describe('gRPC FoodService', () => {
    const BOB = '0192f8a4-6a3e-7c00-8f00-00000000b0b0';
    const ALICE = '0192f8a4-6a3e-7c00-8f00-0000000a11ce';
    let client: FoodServiceGrpcClient;
    let kefir: string;

    const getFood = (
      request: { id: string; languages?: string[] },
      token?: string,
      deadlineMs = 5000,
    ) =>
      new Promise<{ food: GrpcFood }>((resolve, reject) => {
        const metadata = new Metadata();
        if (token) metadata.set('authorization', `Bearer ${token}`);
        client.getFood(
          { languages: [], ...request },
          metadata,
          { deadline: Date.now() + deadlineMs },
          (error, response) =>
            error || !response
              ? reject(error)
              : resolve(response as { food: GrpcFood }),
        );
      });
    /** The gRPC status of a failed call */
    const failure = (call: Promise<unknown>) =>
      call.then(
        () => 'OK',
        (error: ServiceError) => status[error.code],
      );

    beforeAll(async () => {
      client = createFoodServiceClient(grpcAddress, PROTO_DIR);

      // Bob's private food with an unknown protein (null) and a known 0 fiber
      const response = await fetch(`${await app.getUrl()}/v1/foods`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${await identity.token(BOB)}`,
        },
        body: JSON.stringify({
          names: { pl: 'Kefir Boba', en: "Bob's kefir" },
          basis: 'ml',
          per100: { kcal: 51, protein: null, fat: 2, carbs: 4.7, fiber: 0 },
        }),
      });
      expect(response.status).toBe(201);
      kefir = ((await response.json()) as Food).id;
    });

    afterAll(() => client?.close());

    it("returns the user's own private food, with unknown values unset", async () => {
      const { food } = await getFood(
        { id: kefir, languages: ['en-GB', 'pl'] },
        await identity.token(BOB),
      );
      expect(food).toEqual({
        id: kefir,
        name: "Bob's kefir",
        basis: NutrientBasis.NUTRIENT_BASIS_ML,
        per100: { kcal: 51, fatG: 2, carbsG: 4.7, fiberG: 0 },
      });
      // Unset, not 0: "unknown" survives the wire
      expect(food.per100).not.toHaveProperty('proteinG');
    });

    it("answers NOT_FOUND for someone else's private food, with a token or without", async () => {
      expect(
        await failure(getFood({ id: kefir }, await identity.token(ALICE))),
      ).toBe('NOT_FOUND');
      expect(await failure(getFood({ id: kefir }))).toBe('NOT_FOUND');
    });

    it('returns public foods without a token', async () => {
      // Twaróg, from the import tests
      const db = new Client({ connectionString: urls.app });
      await db.connect();
      const { rows } = await db.query<{ id: string }>(
        "SELECT id FROM food WHERE source = 'off' AND source_ref = '5900512300108'",
      );
      await db.end();
      const { id } = rows[0];
      const { food } = await getFood({ id, languages: ['pl'] });
      expect(food).toMatchObject({
        id,
        name: 'Twaróg półtłusty',
        basis: NutrientBasis.NUTRIENT_BASIS_G,
      });
    });

    it('refuses a broken token, even where none is needed', async () => {
      const { privateKey } = await generateKeyPair('ES256');
      const forged = await identity.token(BOB, { key: privateKey });
      expect(await failure(getFood({ id: kefir }, forged))).toBe(
        'UNAUTHENTICATED',
      );
      expect(await failure(getFood({ id: kefir }, 'not-a-jwt'))).toBe(
        'UNAUTHENTICATED',
      );
    });

    it('answers INVALID_ARGUMENT for an id that is not a UUID', async () => {
      expect(await failure(getFood({ id: 'kefir' }))).toBe('INVALID_ARGUMENT');
    });

    const calls = async () =>
      Object.fromEntries(
        (
          await telemetry.points<{ count: number }>('rpc.server.call.duration')
        ).map((point) => [
          `${point.attributes['rpc.method']} ${point.attributes['rpc.response.status_code']}`,
          point.value.count,
        ]),
      ) as Record<string, number | undefined>;

    it('measures every call, by method and status: what the SLOs use', async () => {
      const before = await calls();
      await getFood({ id: kefir }, await identity.token(BOB));
      await failure(getFood({ id: kefir }));
      await failure(getFood({ id: 'kefir' }));
      await failure(getFood({ id: kefir }, 'not-a-jwt'));

      const after = await calls();
      const method = 'fitadel.catalog.v1.FoodService/GetFood';
      for (const code of [
        'OK',
        'NOT_FOUND',
        'INVALID_ARGUMENT',
        'UNAUTHENTICATED',
      ]) {
        const key = `${method} ${code}`;
        expect((after[key] ?? 0) - (before[key] ?? 0)).toBe(1);
      }
    });

    it('counts a call that outlives its deadline, while the handler still waits', async () => {
      const key = 'fitadel.catalog.v1.FoodService/GetFood DEADLINE_EXCEEDED';
      const before = (await calls())[key] ?? 0;
      // Postgres stops answering: the catalog's query hangs, the caller gives up
      execFileSync('docker', ['pause', container.getId()]);
      try {
        expect(await failure(getFood({ id: kefir }, undefined, 300))).toBe(
          'DEADLINE_EXCEEDED',
        );
        await new Promise((resolve) => setTimeout(resolve, 100));
        expect(((await calls())[key] ?? 0) - before).toBe(1);
      } finally {
        execFileSync('docker', ['unpause', container.getId()]);
      }
    });
  });

  describe('GET /v1/foods (search)', () => {
    const search = async (query: string) => {
      const response = await fetch(`${await app.getUrl()}/v1/foods?${query}`);
      const body = (await response.json()) as SearchResultDto & ProblemDetails;
      return { response, body };
    };
    const names = (body: SearchResultDto) =>
      body.items.map((food) => food.name);

    // A popular German food and two less popular Polish ones, all with the same name
    beforeAll(async () => {
      const client = new Client({ connectionString: urls.app });
      await client.connect();
      try {
        await client.query(`
          INSERT INTO food (source, source_ref, names, countries, popularity, kcal, updated_at) VALUES
            ('off', 'search-de', '{"de": "Mleko testowe DE"}', '{germany}', 100, 60, now()),
            ('off', 'search-pl', '{"pl": "Mleko testowe PL"}', '{poland}', 0, 60, now()),
            ('off', 'search-pl2', '{"pl": "Mleko testowe zwykłe"}', '{poland}', 5, 60, now())`);
      } finally {
        await client.end();
      }
    });

    it('ranks foods sold in Poland first, then by popularity', async () => {
      const { response, body } = await search('q=mleko%20testowe');
      expect(response.status).toBe(200);
      expect(names(body)).toEqual([
        'Mleko testowe zwykłe',
        'Mleko testowe PL',
        'Mleko testowe DE',
      ]);
      expect(body.nextOffset).toBeNull();
    });

    it('finds partly typed words and ignores Polish characters', async () => {
      expect(names((await search('q=testow%20zwykle')).body)).toEqual([
        'Mleko testowe zwykłe',
      ]);
    });

    it('pages through the results without overlap', async () => {
      const first = (await search('q=mleko%20testowe&limit=2')).body;
      expect(first.nextOffset).toBe(2);
      const second = (await search('q=mleko%20testowe&limit=2&offset=2')).body;
      expect(second.nextOffset).toBeNull();
      expect([...names(first), ...names(second)]).toEqual([
        'Mleko testowe zwykłe',
        'Mleko testowe PL',
        'Mleko testowe DE',
      ]);
    });

    it("doesn't return retired foods", async () => {
      expect((await search('q=boisson')).body.items).toEqual([]);
    });

    it('rejects queries that are too short or pages that are too large', async () => {
      const short = await search('q=a');
      expect(short.response.status).toBe(400);
      expect(short.body.errors).toEqual([
        { path: 'q', message: 'Type at least 2 characters' },
      ]);
      expect((await search('q=mleko&limit=500')).response.status).toBe(400);
    });
  });

  describe("the diary's FoodLogged events", () => {
    const sql = async <T>(text: string, values: unknown[] = []) => {
      const client = new Client({ connectionString: urls.app });
      await client.connect();
      try {
        return (await client.query(text, values)).rows as T[];
      } finally {
        await client.end();
      }
    };
    /** An imported food with this barcode (normalized, 14 digits) */
    const insertFood = async (barcode: string, popularity: number) => {
      const [row] = await sql<{ id: string }>(
        `INSERT INTO food (source, source_ref, barcode, names, kcal, popularity, updated_at)
         VALUES ('off', $1, $2, '{"pl": "Kasza gryczana"}', 343, $3, now())
         RETURNING id`,
        [randomUUID(), barcode, popularity],
      );
      return row.id;
    };
    const event = (foodId: string, eventId = randomUUID()) => ({
      eventId,
      foodId,
      loggedAt: new Date(),
    });
    const encoded = (e: FoodLogged) => FoodLogged.encode(e).finish();
    const countOf = async (foodId: string) =>
      (
        await sql<{ count: number }>(
          'SELECT count FROM food_log_count WHERE food_id = $1',
          [foodId],
        )
      )[0]?.count ?? 0;
    const processed = async (eventId: string) =>
      (
        await sql('SELECT 1 FROM processed_event WHERE event_id = $1', [
          eventId,
        ])
      ).length > 0;
    /** Waits until the consumer has processed the event */
    const processedEventually = async (eventId: string) => {
      const deadline = Date.now() + 20_000;
      while (!(await processed(eventId))) {
        if (Date.now() > deadline)
          throw new Error(`${eventId} never processed`);
        await new Promise((resolve) => setTimeout(resolve, 200));
      }
    };

    it('continues the trace of the request that logged the food', async () => {
      const foodId = await insertFood('04006381333962', 0);
      // As the diary sends it: the context of its create span
      const traceId = randomBytes(16).toString('hex');
      const createSpanId = randomBytes(8).toString('hex');
      const traced = event(foodId);
      const untraced = event(foodId);
      await kafka.publish([
        {
          key: foodId,
          value: encoded(traced),
          headers: { traceparent: `00-${traceId}-${createSpanId}-01` },
        },
        { key: foodId, value: encoded(untraced) },
      ]);
      await processedEventually(untraced.eventId);

      const processSpans = telemetry
        .spans()
        .filter(
          (span) =>
            span.name === 'process diary.food-logged' &&
            span.attributes['messaging.kafka.message.key'] === foodId,
        );
      expect(processSpans).toHaveLength(2);
      const [child, root] = processSpans;
      expect(child.kind).toBe(SpanKind.CONSUMER);
      expect(child.spanContext().traceId).toBe(traceId);
      expect(child.parentSpanContext?.spanId).toBe(createSpanId);
      expect(child.attributes['fitadel.event.outcome']).toBe('counted');
      expect(child.attributes['messaging.consumer.group.name']).toBe('catalog');
      // Without trace headers: a trace of its own
      expect(root.parentSpanContext).toBeUndefined();
      expect(root.spanContext().traceId).not.toBe(traceId);
    });

    /** events.processed so far, by outcome */
    const outcomes = async () =>
      Object.fromEntries(
        (await telemetry.points('events.processed')).map((point) => [
          point.attributes.outcome,
          point.value,
        ]),
      ) as Record<string, number | undefined>;
    /** How much each outcome grew since `before` */
    const grown = async (before: Record<string, number | undefined>) =>
      Object.fromEntries(
        Object.entries(await outcomes())
          .map(([outcome, n]) => [outcome, (n ?? 0) - (before[outcome] ?? 0)])
          .filter(([, n]) => n !== 0),
      );

    it('counts each event once, even when it arrives twice', async () => {
      const before = await outcomes();
      const foodId = await insertFood('04006381333931', 0);
      const twice = event(foodId);
      const marker = event(foodId);
      // One key: one partition, read in this order
      await kafka.publish([
        { key: foodId, value: encoded(twice) },
        { key: foodId, value: encoded(twice) },
        { key: foodId, value: encoded(marker) },
      ]);
      await processedEventually(marker.eventId);
      expect(await countOf(foodId)).toBe(2);
      expect(await grown(before)).toEqual({ counted: 2, duplicate: 1 });
    });

    it('skips a message without a key or headers, and keeps going', async () => {
      const before = await outcomes();
      const foodId = await insertFood('04006381333979', 0);
      const valid = event(foodId);
      // As kafka-console-producer sends a line: no key, a partition of Kafka's choice
      await kafka.publish([{ value: new TextEncoder().encode('lag-check') }]);
      await kafka.publish([{ key: foodId, value: encoded(valid) }]);
      await processedEventually(valid.eventId);
      // Waits for the keyless one too, wherever it landed
      const deadline = Date.now() + 20_000;
      while (!(await grown(before)).undecodable && Date.now() < deadline) {
        await new Promise((resolve) => setTimeout(resolve, 200));
      }
      expect(await grown(before)).toEqual({ undecodable: 1, counted: 1 });
    });

    it("skips messages it can't use, and keeps going", async () => {
      const before = await outcomes();
      const [ageBefore] = await telemetry.points<{ count: number }>(
        'events.age',
      );
      const foodId = await insertFood('04006381333948', 0);
      const unknownFood = event(randomUUID());
      const valid = event(foodId);
      const key = randomUUID();
      await kafka.publish([
        { key, value: new Uint8Array([0xff, 0xff, 0xff]) },
        { key, value: encoded({ ...valid, eventId: 'not-a-uuid' }) },
        { key, value: encoded(unknownFood) },
        { key, value: encoded(valid) },
      ]);
      await processedEventually(valid.eventId);
      expect(await countOf(foodId)).toBe(1);
      // Recorded as processed, so a redelivery is skipped quickly too
      expect(await processed(unknownFood.eventId)).toBe(true);
      expect(await grown(before)).toEqual({
        undecodable: 2,
        'unknown-food': 1,
        counted: 1,
      });
      // Only counted events have an age
      const [age] = await telemetry.points<{ count: number }>('events.age');
      expect(age.value.count - (ageBefore?.value.count ?? 0)).toBe(1);
    });

    it('stops promptly when Kafka is unreachable', async () => {
      // What happens on SIGTERM (onModuleDestroy), with nothing listening on port 9
      const consumer = new FoodLoggedConsumer(
        app.get(PrismaService),
        () =>
          new Consumer({
            clientId: 'catalog-test',
            groupId: `catalog-test-${randomUUID()}`,
            bootstrapBrokers: ['127.0.0.1:9'],
          }),
      );
      consumer.onApplicationBootstrap();
      await new Promise((resolve) => setTimeout(resolve, 1_000));
      const started = Date.now();
      await consumer.onModuleDestroy();
      expect(Date.now() - started).toBeLessThan(5_000);
    });

    it("ranks a barcode's matches by logs in Fitadel, then popularity", async () => {
      const popular = await insertFood('04006381333955', 100);
      const logged = await insertFood('04006381333955', 1);
      const best = async () => {
        const response = await fetch(
          `${await app.getUrl()}/v1/foods/barcode/4006381333955`,
        );
        return ((await response.json()) as BarcodeLookupDto).food.id;
      };
      expect(await best()).toBe(popular);

      const events = [event(logged), event(logged)];
      await kafka.publish(
        events.map((e) => ({ key: logged, value: encoded(e) })),
      );
      await processedEventually(events[1].eventId);
      expect(await best()).toBe(logged);
    });
  });
});

/** A port that is free right now (the OS picks it). */
async function freePort(): Promise<number> {
  const server = createServer();
  await new Promise<void>((resolve) => server.listen(0, resolve));
  const { port } = server.address() as { port: number };
  await new Promise((resolve) => server.close(resolve));
  return port;
}

// Windows has no real POSIX signals: Node can't deliver SIGTERM to another process
// there (it terminates it instead), so this runs on Linux only, e.g. in CI.
const onPosix = process.platform === 'win32' ? describe.skip : describe;

onPosix('shutdown', () => {
  it('exits cleanly on SIGTERM', async () => {
    const port = await freePort();
    // The built bundle, run as a real process: what a container would run
    const server = spawn(
      process.execPath,
      [join(projectRoot, 'dist/main.js')],
      {
        env: {
          ...process.env,
          NODE_ENV: 'production',
          PORT: String(port),
          GRPC_PORT: String(await freePort()),
          DATABASE_URL: urls.app,
          // Telemetry on, with no collector listening (port 9 refuses): shutdown must
          // still exit cleanly when the collector is unreachable
          OTEL_EXPORTER_OTLP_ENDPOINT: 'http://127.0.0.1:9',
          // Events on, with no Kafka listening: the same for the consumer
          EVENTS_ENABLED: 'true',
          KAFKA_BROKERS: '127.0.0.1:9',
        },
      },
    );
    let output = '';
    server.stdout.on('data', (chunk) => (output += chunk));
    server.stderr.on('data', (chunk) => (output += chunk));
    const exited = new Promise<number | null>((resolve) =>
      server.on('exit', resolve),
    );

    // Wait until the server answers
    for (let attempt = 0; ; attempt++) {
      try {
        if ((await fetch(`http://127.0.0.1:${port}/health/live`)).ok) break;
      } catch {
        // not listening yet
      }
      if (attempt > 100) throw new Error(`Server didn't start:\n${output}`);
      await new Promise((resolve) => setTimeout(resolve, 100));
    }

    server.kill('SIGTERM');
    expect(await exited).toBe(0);
    expect(output).toContain('Received SIGTERM, shutting down');
  });
});
