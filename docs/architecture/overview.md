# System overview

The components that run today and how they talk to each other. A change that adds,
changes or removes a component or a connection updates this page when it's archived;
designs copy their "before" from here (see the `architecture-diagrams` skill).

## Components

```mermaid
flowchart LR
  subgraph clients [Clients]
    app([Fitadel app: Android])
    browser([Browser: sign-in pages])
    dev([fitadel-dev CLI])
  end

  gateway[Envoy gateway<br/>routing, token check, rate limit]

  subgraph services [Services]
    identity[identity<br/>OpenID Provider]
    catalog[catalog<br/>foods, search, barcodes]
    diary[diary<br/>goals, diary entries]
  end

  subgraph postgres [PostgreSQL]
    identityDb[(identity)]
    catalogDb[(catalog)]
    diaryDb[(diary)]
  end

  kafka>Kafka: diary.food-logged]
  lgtm[(Grafana stack<br/>traces, metrics, logs)]

  subgraph external [External]
    google{{Google}}
    off{{Open Food Facts}}
    smtp{{SMTP server<br/>Mailpit locally}}
  end

  app -->|opens /oidc/auth| browser
  browser -->|app.fitadel:/signed-in<br/>with a code| app
  app -->|HTTP /oidc| gateway
  browser -->|HTTP /oidc, /interaction| gateway
  dev -->|HTTP /oidc, /api| gateway
  gateway -->|HTTP /oidc, /interaction,<br/>/verify-email, /reset-password| identity
  gateway -->|HTTP /api/catalog/*| catalog
  gateway -->|HTTP /api/diary/*| diary
  gateway -.->|HTTP JWKS| identity

  diary -->|gRPC GetFood| catalog
  diary -.->|outbox relay: FoodLogged| kafka
  kafka -.->|consumer group catalog| catalog

  identity -->|SQL| identityDb
  catalog -->|SQL| catalogDb
  diary -->|SQL| diaryDb

  identity -->|OIDC federation| google
  identity -->|SMTP| smtp
  catalog -->|HTTP barcode lookup| off

  services -.->|OTLP| lgtm
```

Solid arrows are synchronous calls; dashed arrows are asynchronous (events, background
fetches, telemetry).

| Component     | Owns                                                      | Details                                                            |
| ------------- | --------------------------------------------------------- | ------------------------------------------------------------------ |
| Fitadel app   | What people see and do, and who is signed in on the phone | [app README](../../apps/clients/app/README.md)                     |
| Envoy gateway | The public entry point: routing, rate limiting            | [ADR-0009](../adr/0009-envoy-api-gateway.md)                       |
| `identity`    | Accounts, sign-in, tokens, JWKS                           | [Authentication](authentication.md)                                |
| `catalog`     | Foods, search, barcode lookup, how often foods are logged | [catalog README](../../apps/services/catalog/README.md)            |
| `diary`       | Goals, daily budgets, diary entries                       | [ADR-0010](../adr/0010-goals-and-diary-in-one-service.md)          |
| Kafka         | Events between services, written through an outbox        | [ADR-0012](../adr/0012-kafka-events-with-outbox.md)                |
| Grafana stack | Traces, metrics, logs, dashboards and alerts              | [ADR-0013](../adr/0013-monitoring-with-slos-and-alerts-as-code.md) |

Not shown, to keep the diagram readable: the catalog and the diary also verify access
tokens themselves against identity's JWKS, and each service has its own database roles
in the one PostgreSQL server.
