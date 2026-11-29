# Observability

Configuration for the local [grafana/otel-lgtm](https://github.com/grafana/docker-otel-lgtm)
container (`lgtm` in [compose.yaml](../../compose.yaml)): the OpenTelemetry Collector,
Prometheus, Tempo, Loki and Grafana in one container. The services send it OTLP
([shared-telemetry](../../libs/shared/telemetry/README.md)). Dashboards, rules and alerts
live here as files, mounted into the container and recreated on every start
([ADR-0013](../../docs/adr/0013-monitoring-with-slos-and-alerts-as-code.md)).

Grafana: http://localhost:3001 (no login locally).

## Dashboards

In Grafana's **Fitadel** folder, from [dashboards/](dashboards):

| Dashboard             | What it shows                                                                  |
| --------------------- | ------------------------------------------------------------------------------ |
| Fitadel: services     | rate, errors and p95 latency per service and route; calls out; database pool   |
| Fitadel: events       | the diary's outbox, the topic, the catalog's lag, outcomes and the events' age |
| Fitadel: GetFood SLOs | the SLOs over 28 days, error budget left, burn rates, calls and latency        |

Latency panels show exemplars: a dot is one request, and clicking it opens its trace in
Tempo. Grafana refuses to save a provisioned dashboard, so the files stay the source: to
change one, edit it in Grafana, export it as JSON and replace the file.

## SLOs and alerts

The catalog's `GetFood` (what the diary calls when a food is logged) has two SLOs over
28 days, from the catalog's own `rpc.server.call.duration` histogram:

| SLO          | Target                   | Bad calls                                                   |
| ------------ | ------------------------ | ----------------------------------------------------------- |
| Availability | 99.9% succeed            | failed on the catalog's side (`UNAVAILABLE`, `INTERNAL`, …) |
| Latency      | 99% finish within 100 ms | slower than 0.1 s (a tenth of the diary's 1 s deadline)     |

Client errors (`NOT_FOUND`, `INVALID_ARGUMENT`, `UNAUTHENTICATED`) are right answers,
not failures. The **error budget** is what the target leaves: 0.1% of calls may fail,
1% may be slow. The **burn rate** is how fast it's spent: at 1 it lasts exactly the 28
days, at 14.4 it's gone in two.

Prometheus records each SLO's error ratio over 5m, 30m, 1h and 6h
([rules/getfood-slo.rules.yaml](rules/getfood-slo.rules.yaml)); Grafana evaluates the
alerts ([grafana-alerting.yaml](grafana-alerting.yaml)) and emails them to Mailpit
(http://localhost:8025). Each alert links to the dashboard panel that shows it.

| Alert                       | Fires when                                                        |
| --------------------------- | ----------------------------------------------------------------- |
| GetFood …: fast burn (page) | burn rate above 14.4 over both 1h and 5m, for 2 minutes           |
| GetFood …: slow burn        | burn rate above 6 over both 6h and 30m, for 15 minutes            |
| Events not leaving outbox   | the oldest unsent FoodLogged is over 5 minutes old, for 5 minutes |
| Catalog not catching up     | the catalog's lag hasn't been zero for 15 minutes                 |
| Server errors               | over 5% of a service's requests get 5xx (with traffic), 10 min    |

Two windows per alert: the long one says the budget is really being spent, the short one
that it still is, so the alert stops soon after the problem does.

### Trying it

Locally there are no users, so a script stands in for them (no token needed: it asks
for public foods, and 10% unknown ids, which answer `NOT_FOUND`):

```sh
node tools/load/getfood.mjs --rate 10 --duration 900   # GetFood, 10 calls a second
docker compose pause postgres     # the catalog's queries fail: the fast burn fires
docker compose unpause postgres   # it resolves a few minutes later
```

The rules have unit tests, run with the image's promtool:

```sh
docker run --rm -v "$PWD/tools/observability/rules:/rules:ro" -w /rules   --entrypoint /otel-lgtm/prometheus/promtool grafana/otel-lgtm:0.38.1   test rules getfood-slo.test.yaml
```

## Files

| File                                                 | Mounted as                                             |
| ---------------------------------------------------- | ------------------------------------------------------ |
| [grafana-datasources.yaml](grafana-datasources.yaml) | the image's data sources (a copy, one change)          |
| [grafana-dashboards.yaml](grafana-dashboards.yaml)   | a dashboard provider next to the image's own           |
| [otelcol-kafka.yaml](otelcol-kafka.yaml)             | a second collector config: Kafka's consumer lag        |
| [prometheus.yaml](prometheus.yaml)                   | the image's Prometheus config (a copy, plus our rules) |
| [rules/](rules)                                      | recording rules (`*.rules.yaml`) and their tests       |
| [grafana-alerting.yaml](grafana-alerting.yaml)       | alert rules, the email contact point, the policy       |

A file that replaces one of the image's is a copy of it with our changes marked.
Re-check those against the new image's files when upgrading it.

Changes take effect when the container is recreated: `docker compose up -d lgtm`.
