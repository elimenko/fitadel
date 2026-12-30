# Architecture decision records

This folder records significant architecture decisions: the context, the options
considered, the decision and its consequences.

## When to write one

When a decision is expensive to reverse, or likely to raise the question "why?".
Write it before significant work depends on the decision, not after the fact.

## How

1. Copy [template.md](template.md) to `NNNN-short-title.md`, using the next free number.
2. Fill it in, and add it to the index below.
3. Accepted ADRs are not edited. To change a decision, write a new ADR and mark the old
   one `Superseded by ADR-NNNN`.

## Index

| ADR                                                     | Title                                                                    | Status   |
| ------------------------------------------------------- | ------------------------------------------------------------------------ | -------- |
| [0001](0001-record-architecture-decisions.md)           | Record architecture decisions                                            | Accepted |
| [0002](0002-nx-monorepo-with-pnpm-workspaces.md)        | Use an Nx monorepo with pnpm workspaces                                  | Accepted |
| [0003](0003-bundler-module-resolution.md)               | Use bundler module resolution for TypeScript                             | Accepted |
| [0004](0004-jest-unit-test-runner.md)                   | Use Jest as the unit test runner                                         | Accepted |
| [0005](0005-postgresql-primary-database.md)             | Use PostgreSQL as the primary database                                   | Accepted |
| [0006](0006-postgresql-catalog-search.md)               | Use PostgreSQL trigram and full-text search for the food catalog         | Accepted |
| [0007](0007-prisma-database-access.md)                  | Use Prisma for database access and migrations                            | Accepted |
| [0008](0008-oidc-provider.md)                           | Use oidc-provider for the OpenID Provider                                | Accepted |
| [0009](0009-envoy-api-gateway.md)                       | Use Envoy as the API gateway                                             | Accepted |
| [0010](0010-goals-and-diary-in-one-service.md)          | Keep goals and the food diary in one service                             | Accepted |
| [0011](0011-grpc-between-services.md)                   | Use gRPC for synchronous calls between services                          | Accepted |
| [0012](0012-kafka-events-with-outbox.md)                | Use Kafka with a transactional outbox for events between services        | Accepted |
| [0013](0013-monitoring-with-slos-and-alerts-as-code.md) | Monitor with OpenTelemetry and SLO burn-rate alerts kept as code         | Accepted |
| [0014](0014-spec-driven-development-with-openspec.md)   | Use spec-driven development with OpenSpec                                | Accepted |
| [0015](0015-flutter-for-android-and-web.md)             | Use Flutter for the Android and web app                                  | Accepted |
| [0016](0016-app-layers-with-riverpod.md)                | Structure the app in layers, with Riverpod for state                     | Accepted |
| [0017](0017-design-tokens-from-one-source.md)           | Generate design tokens for the app and the sign-in pages from one source | Accepted |
| [0018](0018-android-sign-in-through-the-browser.md)     | Sign in to the Android app through the phone's browser                   | Accepted |
