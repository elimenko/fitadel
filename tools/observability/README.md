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

| Dashboard         | What it shows                                                                  |
| ----------------- | ------------------------------------------------------------------------------ |
| Fitadel: services | rate, errors and p95 latency per service and route; calls out; database pool   |
| Fitadel: events   | the diary's outbox, the topic, the catalog's lag, outcomes and the events' age |

Latency panels show exemplars: a dot is one request, and clicking it opens its trace in
Tempo. Grafana refuses to save a provisioned dashboard, so the files stay the source: to
change one, edit it in Grafana, export it as JSON and replace the file.

## Files

| File                                                 | Mounted as                                      |
| ---------------------------------------------------- | ----------------------------------------------- |
| [grafana-datasources.yaml](grafana-datasources.yaml) | the image's data sources (a copy, one change)   |
| [grafana-dashboards.yaml](grafana-dashboards.yaml)   | a dashboard provider next to the image's own    |
| [otelcol-kafka.yaml](otelcol-kafka.yaml)             | a second collector config: Kafka's consumer lag |

A file that replaces one of the image's is a copy of it with our changes marked.
Re-check those against the new image's files when upgrading it.

Changes take effect when the container is recreated: `docker compose up -d lgtm`.
