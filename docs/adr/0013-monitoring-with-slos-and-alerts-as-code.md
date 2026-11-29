# ADR-0013: Monitor with OpenTelemetry and SLO burn-rate alerts kept as code

- **Status:** Accepted
- **Date:** 2026-11-29

## Context

All three services export traces, metrics and logs with OpenTelemetry to a local
Grafana stack (`grafana/otel-lgtm`: Prometheus, Tempo, Loki and Grafana in one
container). That setup was chosen in Phase 1 without an ADR. What it lacks:

- **Traces end at service boundaries.** The diary's gRPC call to the catalog isn't
  instrumented. An event crosses Kafka through the outbox
  ([ADR-0012](0012-kafka-events-with-outbox.md)), where it's sent later, by the relay,
  outside the request that caused it.
- **No signal for the events pipeline:** nothing shows a growing outbox or a consumer
  falling behind.
- **No targets and no alerts.** [ADR-0011](0011-grpc-between-services.md) asks for a
  catalog SLO for `GetFood`, well below the diary's 1 s deadline, that alerts before
  callers see errors.
- **Nothing is reproducible.** Dashboards made by clicking in Grafana live only in its
  volume.

How we alert now will carry over to production (Phase 8), so it's decided before the
rules are written.

## Considered options

1. **SLOs with burn-rate alerts; dashboards, recording rules and alert rules as files
   in the repository.**
   - Pros:
     - Alerts fire on what users feel, failed or slow requests, and on how fast the
       error budget is being spent. A short blip doesn't page; a steady leak does.
     - The rules are reviewed in pull requests and recreated on every start.
   - Cons:
     - SLO rules are more work to write and explain than a threshold.
     - Grafana's JSON is verbose to review.
2. **Threshold alerts on causes** (error count, CPU, connection pool), made in the
   Grafana UI.
   - Pros: quick to set up, and familiar.
   - Cons:
     - Noisy: a cause often doesn't hurt anyone, and an incident from a cause nobody
       predicted goes unnoticed.
     - UI-made rules drift, and they're lost with the volume.
3. **An SLO generator** (Sloth, Pyrra) that writes the rules from a short SLO spec.
   - Pros: less hand-written PromQL, and the burn-rate windows come out right by
     construction.
   - Cons: another tool and format, and it hides exactly the mechanics this project
     sets out to learn.
4. **A hosted APM** (Datadog, New Relic, Grafana Cloud's SLO app).
   - Pros: SLOs, alerting and dashboards ready-made.
   - Cons: costs money, ties us to a vendor's agent or UI, and nothing to run locally.

## Decision

We will define **SLOs with multi-window burn-rate alerts**, and keep **dashboards,
recording rules and alert rules as files** in the repository (option 1), because alerts
on symptoms catch what users notice and stay quiet otherwise. Everything stays on
OpenTelemetry, so the backend can change later.

- **One trace per user action:**
  - gRPC calls are traced with OTel's gRPC instrumentation.
  - Kafka has no OTel instrumentation for our client. We follow OTel's messaging
    conventions by hand:
    - In the request, the diary records a `create` span and stores its trace context
      in the outbox row.
    - The relay's `send` span _links_ to each event it carries, because one send serves
      many requests.
    - The catalog's `process` span continues the event's trace as its child.
- **Signals for events:**
  - The diary reports how many events are unsent, and how old the oldest one is.
  - The catalog counts processed events by outcome, and measures how old an event is
    when it's counted.
  - Consumer lag is measured outside the services, by the OTel collector reading Kafka,
    because a consumer that has died can't report its own lag.
- **SLOs for `GetFood`,** measured in the catalog by a histogram we record ourselves,
  over 28 days:
  - **99.9% of calls succeed.** Client errors count as successes: `NOT_FOUND`,
    `INVALID_ARGUMENT`, `UNAUTHENTICATED`.
  - **99% of calls finish within 100 ms,** a tenth of the diary's deadline.
- **Alerting:**
  - Recording rules live in Prometheus, as standard rule files that carry over to
    production.
  - Alert rules, the contact point and the notification policy live in Grafana, which
    evaluates them; the image has no Alertmanager.
  - Burn-rate pairs come from the Google SRE workbook: 1 h and 5 m at 14.4×, and 6 h and
    30 m at 6×.
  - Besides the SLOs: the outbox's oldest event older than 5 minutes, consumer lag that
    isn't shrinking, and a service's 5xx rate.
  - Notifications are email, sent locally to Mailpit.
- **Files:** everything is under `tools/observability/` and mounted into the container.
  Where we override one of the image's own files, it's a copy with our changes marked.

## Consequences

**Positive**

- One trace shows a food logged in the diary, its event, and its count in the catalog.
- Alerts mean users are, or soon will be, affected. The error budget makes "how
  reliable is enough" explicit.
- Dashboards and alerts are versioned, reviewed, and the same on every machine.

**Negative**

- Kafka tracing is our own code, to maintain until our client gets an instrumentation.
- Overridden image files must be re-checked on every image upgrade.
- Locally there's too little traffic for a 28-day SLO to mean much; a load script
  stands in for users.
- Grafana-managed alert rules are Grafana's format, not Prometheus's. Moving to
  Alertmanager would mean rewriting them; the recording rules stay.

**Follow-ups**

- **Phase 8:** the same files against the production backend, real notification
  channels, and SLOs for user-facing endpoints.
- **Possibly later:** tracing at the gateway (Envoy), and sampling once traffic makes
  keeping every trace costly.
