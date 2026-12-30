import { type INestApplication, Logger, Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type Provider from 'oidc-provider';
import type { Env } from '../config/env';
import { PrismaModule } from '../prisma/prisma.module';
import { PrismaService } from '../prisma/prisma.service';
import { OidcCleanup } from './oidc-cleanup';
import { createProvider } from './provider';

/** Injection token for the oidc-provider instance; mountProvider puts it at /oidc. */
export const OIDC_PROVIDER = Symbol('OIDC_PROVIDER');

/**
 * The OpenID Provider is a Koa app; Express strips the /oidc prefix before handing
 * requests over, and the issuer URL (OIDC_ISSUER) tells it where it lives.
 *
 * Call it before the app starts: then these requests don't pass the request log. Their
 * answers send the browser to addresses that hold a code.
 */
export function mountProvider(app: INestApplication): void {
  app.use('/oidc', app.get<Provider>(OIDC_PROVIDER).callback());
}

@Module({
  imports: [PrismaModule],
  providers: [
    {
      provide: OIDC_PROVIDER,
      inject: [ConfigService, PrismaService],
      useFactory: (config: ConfigService<Env, true>, prisma: PrismaService) =>
        createProvider({
          env: {
            NODE_ENV: config.get('NODE_ENV', { infer: true }),
            OIDC_ISSUER: config.get('OIDC_ISSUER', { infer: true }),
            OIDC_API_AUDIENCE: config.get('OIDC_API_AUDIENCE', { infer: true }),
            OIDC_JWKS: config.get('OIDC_JWKS', { infer: true }),
            OIDC_COOKIE_KEYS: config.get('OIDC_COOKIE_KEYS', { infer: true }),
          },
          prisma,
          logger: new Logger('OpenIdProvider'),
        }),
    },
    OidcCleanup,
  ],
  exports: [OIDC_PROVIDER],
})
export class OidcModule {}
