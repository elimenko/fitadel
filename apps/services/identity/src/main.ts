// Must be the first import: it instruments modules as they load
import { shutdownTelemetry } from '@fitadel/telemetry';

import { ConfigService } from '@nestjs/config';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { Logger } from 'nestjs-pino';
import { join } from 'node:path';
import { AppModule } from './app/app.module';
import { trustProxies } from './app/proxy';
import type { Env } from './config/env';
import { ASSETS_PATH } from './interaction/assets';
import { OIDC_PROVIDER } from './oidc/oidc.module';
import type Provider from 'oidc-provider';

async function bootstrap() {
  // Buffer Nest's startup logs until the pino logger is ready
  const app = await NestFactory.create<NestExpressApplication>(AppModule, {
    bufferLogs: true,
  });
  const logger = app.get(Logger);
  app.useLogger(logger);
  const config = app.get<ConfigService<Env, true>>(ConfigService);
  trustProxies(app, config.get('TRUST_PROXY_HOPS', { infer: true }));

  // The font and the pictures of the sign-in pages. The build copies them next to this
  // file. Browsers ask again after a day, so that a new logo soon reaches their tabs too.
  app.useStaticAssets(join(__dirname, 'assets'), {
    prefix: ASSETS_PATH,
    maxAge: '1d',
  });

  // The OpenID Provider is a Koa app; Express strips the /oidc prefix before handing
  // requests over, and the issuer URL (OIDC_ISSUER) tells it where it lives.
  app.use('/oidc', app.get<Provider>(OIDC_PROVIDER).callback());

  // SIGTERM (Kubernetes, docker stop) or SIGINT (Ctrl+C): stop accepting requests,
  // finish in-flight ones and close the database pool, then flush telemetry last,
  // so the shutdown itself is still traced and logged.
  for (const signal of ['SIGTERM', 'SIGINT'] as const) {
    process.once(signal, async () => {
      logger.log(`Received ${signal}, shutting down`);
      await app.close();
      await shutdownTelemetry();
      process.exit(0);
    });
  }

  const port = config.get('PORT', { infer: true });
  await app.listen(port);
  // Set when Nx waits for this server to be ready
  if (process.env.NX_READY_SIGNAL_SOCKET) {
    try {
      // Function keeps TypeScript and bundlers from rewriting or bundling the import
      const load = new Function('s', 'return import(s)') as (
        s: string,
      ) => Promise<{ emitReadySignal(server: unknown): boolean }>;
      (await load('@nx/js/ready-signal')).emitReadySignal(app.getHttpServer());
    } catch {
      // @nx/js isn't installed
    }
  }
  logger.log(`Identity service is running on: http://localhost:${port}`);
}

bootstrap();
