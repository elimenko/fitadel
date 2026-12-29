# Fitadel

A calorie and nutrition tracker for web and Android: set a goal, log food by search,
barcode or AI-assisted entry, and track your daily budget.

> **Status:** early development. See the [roadmap](docs/roadmap.md).

## Why this architecture

Fitadel is also an architecture exercise. It deliberately uses a production-grade,
distributed stack that a personal tracker wouldn't strictly need: microservices, gRPC,
Kafka and Kubernetes. The goal is to practice and demonstrate how such systems are
built, tested and operated. Decisions and their trade-offs are recorded as ADRs in
`docs/adr`.

## Planned stack

- **Monorepo:** Nx, pnpm, TypeScript
- **App:** Flutter, one codebase for Android and web
- **Backend:** NestJS microservices, gRPC (sync), Kafka (async)
- **Data:** PostgreSQL, Redis
- **Identity:** own OpenID Connect provider
- **Infrastructure:** AWS, Terraform, Kubernetes, GitHub Actions
- **Observability:** OpenTelemetry, Grafana, Prometheus, Loki, Tempo

## Getting started

Prerequisites: Node.js 24 (see `.nvmrc`) and pnpm 12 (`corepack enable` picks up the
pinned version). The app also needs [Flutter](#setting-up-a-new-machine).

```sh
pnpm install
pnpm nx graph   # explore the project graph
```

### Local infrastructure

Backing services run in Docker: PostgreSQL, an observability stack
([grafana/otel-lgtm](https://github.com/grafana/docker-otel-lgtm)) that receives
OpenTelemetry data, [Mailpit](https://mailpit.axllent.org), which catches every
email the services send, and the [Envoy](https://www.envoyproxy.io) API gateway
([ADR-0009](docs/adr/0009-envoy-api-gateway.md)). Prerequisite: Docker with Compose v2.

```sh
cp .env.example .env    # then adjust the values
docker compose up -d    # start, wait for "healthy" in docker compose ps
docker compose down     # stop; add -v to also delete the data volumes
```

Grafana runs at http://localhost:3001, with traces (Tempo), metrics (Prometheus)
and logs (Loki) from the services, and dashboards kept as code
([tools/observability](tools/observability/README.md)). Mailpit's inbox is at http://localhost:8025.
Kafka, for events between services ([ADR-0012](docs/adr/0012-kafka-events-with-outbox.md)),
listens on `localhost:9092`; `kafka-init` creates its topics and exits.

The gateway at http://localhost:8080 is the one entry point for clients: identity's
pages under `/oidc`, `/interaction`, `/verify-email` and `/reset-password`, and each API
under `/api/<service>/` (`/api/catalog/v1/foods` reaches the catalog as `/v1/foods`).
It forwards to the services running on the host ([tools/gateway](tools/gateway/envoy.yaml));
its admin interface (stats, configuration) is at http://localhost:9901.

A fresh data volume provisions each service's database and roles on first start
([tools/db](tools/db)). For an existing volume, run a service's script once, e.g.
`docker compose exec postgres bash /docker-entrypoint-initdb.d/catalog.sh`.

### Running a service

```sh
cp apps/services/catalog/.env.example apps/services/catalog/.env
pnpm nx run catalog:prisma migrate deploy   # apply database migrations
pnpm nx serve catalog                       # http://localhost:3000/health/ready
pnpm nx run catalog:integration             # integration tests (needs Docker)
```

Each service documents itself, e.g. [the catalog](apps/services/catalog/README.md)
(database roles, the Open Food Facts import).

### Running the app

```sh
flutter pub get                               # installs the Dart packages
cd apps/clients/app && flutter run -d chrome  # or without -d, on a connected phone
```

Its components can be seen on their own, in every state and theme, in the
[playground](apps/clients/widgetbook/README.md).

### Setting up a new machine

Everything machine-specific is gitignored; this recreates it (macOS, Linux, or Windows
with Git Bash). What differs by OS is in [platform notes](docs/development/platforms.md):

1. Install Node.js 24 (`.nvmrc`), run `corepack enable`, install Docker Desktop.
2. `pnpm install`
3. `cp .env.example .env` and replace every `change-me` with a random value, e.g.
   from `openssl rand -hex 24`. They are local only; a fresh volume uses them.
4. `docker compose up -d`
5. For each service: copy its `.env.example` to `.env`, then
   `pnpm nx run <service>:prisma migrate deploy`.
6. Identity only: `pnpm nx run identity:generate-keys` (signing and cookie keys).
7. For the app: Flutter at the exact version in `pubspec.yaml`, and for Android also
   JDK 21 and the Android SDK ([how, by OS](docs/development/platforms.md#set-up-by-os)).
   Then `flutter pub get`; `flutter doctor` tells what's missing.
8. OpenSpec settings live per machine: `pnpm exec openspec config set telemetry.enabled false`,
   then `pnpm exec openspec config profile` and pick the core workflows plus `verify`.
9. Optional: import foods into the catalog ([catalog README](apps/services/catalog/README.md)),
   register an account through identity's sign-in page, then
   `pnpm nx run fitadel-dev:login` ([fitadel-dev](tools/fitadel-dev/README.md)).

## Repository layout

```
apps/
  clients/    the app (Flutter) and the playground with its components
  services/   backend services
libs/
  clients/    Dart packages of the app: design system, lint rules
  services/   what services share: contracts, token checks, HTTP conventions, telemetry
  shared/     what both sides use: the design tokens
openspec/
  specs/      the system's behavior, one spec per capability
  changes/    proposed and in-progress changes; archive/ keeps finished ones
```

## Data

Food data comes from [Open Food Facts](https://world.openfoodfacts.org), available
under the [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/1-0/).
Import a dump into the catalog with
`pnpm nx run catalog:import-off <openfoodfacts-products.jsonl.gz>`
([download](https://world.openfoodfacts.org/data)).

## License

[MIT](LICENSE)
