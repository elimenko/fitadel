# shared-telemetry

OpenTelemetry for NestJS services: traces, metrics and logs over OTLP, configured by the
standard `OTEL_*` environment variables (see a service's `.env.example`).

Importing the package starts the SDK. Auto-instrumentation patches modules (http,
express, pg, gRPC, pino) when they are first loaded, so it must be the first import in
`main.ts`:

```ts
// Must be the first import: it instruments modules as they load
import { shutdownTelemetry } from '@fitadel/shared-telemetry';
```

On shutdown, call `shutdownTelemetry()` after closing the app, so the shutdown itself is
still traced and logged. It never throws: an unreachable collector must not turn a clean
exit into a failure.

The instrumentation libraries are loaded from `node_modules` at runtime, so each service
lists them in its own `package.json` as well (webpack keeps them external).

gRPC calls between services (`@grpc/grpc-js`) are traced on both sides: the caller's
trace context travels in the call's metadata, so the callee's spans join its trace.

## In tests

`@fitadel/shared-telemetry/testing` records spans and metrics in memory, for code that
makes its own (the `@opentelemetry/api`), such as the Kafka spans:

```ts
import { recordTelemetry } from '@fitadel/shared-telemetry/testing';

// Before the code under test takes its meters: a meter taken earlier stays a no-op
const telemetry = recordTelemetry();
// … later
telemetry.spans(); // ended spans
await telemetry.points('outbox.events.unpublished'); // a metric's data points
```

Auto-instrumentation doesn't run under Jest, which loads modules itself, so HTTP, pg and
gRPC spans only appear in a real process.
