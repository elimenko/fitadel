import { ConfigModule, ConfigService } from '@nestjs/config';
import { LoggerModule } from 'nestjs-pino';
import type { Options } from 'pino-http';
import { type Env, validateEnv } from '../config/env';

/**
 * Structured JSON logs, plus one log line per HTTP request. The integration tests read
 * the same log.
 */
export function logOptions(config: ConfigService<Env, true>): Options {
  return {
    level: config.get('LOG_LEVEL', { infer: true }),
    // Credentials never reach the logs: anyone who can read them could replay a
    // session cookie or an access token. The address that an answer sends the browser to
    // can hold a code.
    redact: {
      paths: [
        'req.headers.authorization',
        'req.headers.cookie',
        'res.headers["set-cookie"]',
        'res.headers.location',
      ],
      censor: '[redacted]',
    },
    autoLogging: {
      ignore: (request) => request.url?.startsWith('/health/') ?? false,
    },
    // Human-readable output for local development; JSON everywhere else
    transport:
      config.get('NODE_ENV', { infer: true }) === 'development'
        ? { target: 'pino-pretty', options: { singleLine: true } }
        : undefined,
  };
}

/**
 * Modules every entry point needs (the HTTP service and the import command): validated
 * configuration and structured logging.
 */
export const coreModules = [
  // Reads process.env only. Locally, Nx loads the project's .env file into it.
  ConfigModule.forRoot({
    isGlobal: true,
    ignoreEnvFile: true,
    validate: validateEnv,
  }),
  LoggerModule.forRootAsync({
    inject: [ConfigService],
    useFactory: (config: ConfigService<Env, true>) => ({
      pinoHttp: logOptions(config),
    }),
  }),
];
