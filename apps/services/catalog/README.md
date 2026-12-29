# Catalog service

The food catalog: foods with nutrition values per 100 g or 100 ml, their servings and
barcodes. Imported foods come from [Open Food Facts](https://world.openfoodfacts.org);
users add their own. Clients use its REST API; other services read foods over gRPC.
Built with NestJS and Prisma ([ADR-0007](../../../docs/adr/0007-prisma-database-access.md))
on PostgreSQL; search uses trigram and full-text indexes
([ADR-0006](../../../docs/adr/0006-postgresql-catalog-search.md)).

## Running it

Prerequisites: the local infrastructure from the [root README](../../../README.md)
(`docker compose up -d`).

```sh
cp apps/services/catalog/.env.example apps/services/catalog/.env
pnpm nx run catalog:prisma migrate deploy   # apply migrations
pnpm nx serve catalog                       # http://localhost:3000/health/ready
```

| Target                                | What it does                                       |
| ------------------------------------- | -------------------------------------------------- |
| `nx test catalog`                     | unit tests                                         |
| `nx run catalog:integration`          | tests against a throwaway Postgres (needs Docker)  |
| `nx run catalog:prisma <args>`        | the Prisma CLI, as the migrator role               |
| `nx run catalog:import-off <dump.gz>` | import an Open Food Facts dump (below)             |
| `nx run catalog:openapi`              | regenerate `openapi.json` (CI checks it's current) |

API docs: Swagger UI at http://localhost:3000/docs (not in production), the OpenAPI
description in [openapi.json](openapi.json). Errors use RFC 9457 problem details.
Ready-made requests: [catalog.http](catalog.http) (VS Code REST Client, JetBrains HTTP
Client).

## Barcode lookup

`GET /v1/foods/barcode/{code}` takes the barcode as printed (EAN-8, UPC-A, EAN-13 or
GTIN-14) and stores and compares it as GTIN-14. A wrong check digit is a `400`: a digit
was probably mistyped.

1. **The catalog.** Every visible food with that barcode, best first: the user's own
   private copy, then a community food, then imported ones. Within each, the food
   logged most often in Fitadel comes first, then the one scanned most at Open Food
   Facts. The best one is returned, the rest as `alternatives`.
2. **Open Food Facts, live** (only when the catalog has none). The export lacks products
   the API has. A usable product goes through the same cleaning rules as the import and
   is stored, so the next scan is a database hit. The call gives up after
   `OFF_TIMEOUT_MS` (2 s).
3. **Not found** (`404`). A barcode Open Food Facts doesn't have, or has without usable
   data, isn't asked about again for a day. Timeouts and errors aren't remembered:
   they say nothing about the product.

Foods fetched live keep `from_dump = false`, so an import doesn't retire them for
missing from the export.

## Custom foods

Users add foods the catalog lacks, and personal corrections of existing ones:

| Endpoint                | What it does                                                 |
| ----------------------- | ------------------------------------------------------------ |
| `POST /v1/foods`        | create (`basedOnId`: a personal copy of another food)        |
| `GET /v1/foods/{id}`    | read one food, also when retired (diary entries refer to it) |
| `PUT /v1/foods/{id}`    | replace your own food                                        |
| `DELETE /v1/foods/{id}` | retire your own food (never deleted)                         |

The rules:

- New foods are **private**: only their owner sees them, in lookups and search too.
  Contributors may make foods **public**, for everyone.
- Only a food's creator may change or retire it. For other foods (imported, or someone
  else's) you create your own copy, which ranks first for you.
- One public user food per barcode, and one per user and barcode among private foods. A
  unique index enforces this while writing, so two simultaneous requests can't both
  pass. The second gets `409` with `existingFoodId`.
- Invisible foods answer `404`, not `403`, so the API doesn't reveal that someone's
  private food exists.

**Users** are identity's accounts. Requests carry an access token,
`Authorization: Bearer <token>`, verified here with identity's published keys
([@fitadel/auth](../../../libs/services/auth),
[authentication.md](../../../docs/architecture/authentication.md)). Reading (search,
barcode, a food by id) works without one; adding, changing and retiring foods need one.
Endpoints only see a `Viewer { id, roles }`.

Clients call the catalog through the gateway, under `/api/catalog/` (ADR-0009), which
checks the token first. A new public endpoint needs `@Public()` here and an entry in the
gateway's public list ([tools/gateway/envoy.yaml](../../../tools/gateway/envoy.yaml)); an
integration test fails when a route without `@Public()` answers without a token.

```sh
# A token from tools/fitadel-dev (sign in once with `pnpm nx run fitadel-dev:login`)
TOKEN=$(node tools/fitadel-dev/dist/main.js token)
curl -X POST localhost:8080/api/catalog/v1/foods -H "Authorization: Bearer $TOKEN"   -H 'Content-Type: application/json'   -d '{"names":{"en":"My oats"},"per100":{"kcal":380,"protein":13,"fat":7,"carbs":60}}'
```

## Search

`GET /v1/foods?q=…&limit=20&offset=0` searches names in every language and the brand,
ignoring case and accents (`zolty` finds `żółty`). It combines two indexes on
`food_search_text(names, brand)`: trigrams tolerate typos, prefixes match partly typed
words (`serek wiej`). Results come sold-in-Poland first, then by match quality and
popularity. There's no total count, which would cost as much as the slowest search;
`nextOffset` is null on the last page.

The service depends on the `FoodSearch` interface, so a search engine could replace the
PostgreSQL implementation (ADR-0006). Most queries take 15–50 ms on 1.3 million foods;
very common words (`protein`) take up to about 200 ms, since every match is scored.

## gRPC for other services

Other services read foods over gRPC on `GRPC_PORT` (default 50051), from the same
process as the REST API ([ADR-0011](../../../docs/adr/0011-grpc-between-services.md)).
The gateway never routes this port. The contract is in
[libs/services/catalog-grpc](../../../libs/services/catalog-grpc).

`FoodService.GetFood` follows the REST API's rules: the caller forwards the user's
access token in the `authorization` metadata, and without one only public foods are
found.

| Status             | When                                                   |
| ------------------ | ------------------------------------------------------ |
| `NOT_FOUND`        | no such food, or someone else's private food           |
| `INVALID_ARGUMENT` | the id is not a UUID                                   |
| `UNAUTHENTICATED`  | a token that isn't valid (never treated as "no token") |
| `UNAVAILABLE`      | identity's signing keys can't be fetched; try again    |

**SLOs** for `GetFood`, over 28 days: 99.9% of calls succeed (client errors count as
successes) and 99% finish within 100 ms, well below the diary's 1 s deadline. Every gRPC
call is measured (`rpc.server.call.duration`, by method and status); dashboard, rules
and alerts are in [tools/observability](../../../tools/observability/README.md#slos-and-alerts).

## Events from the diary

The catalog counts how often each food is logged in Fitadel, from the diary's
`FoodLogged` events in Kafka
([ADR-0012](../../../docs/adr/0012-kafka-events-with-outbox.md),
[contract](../../../libs/services/diary-events/README.md)), in `food_log_count`. The count ranks
barcode matches; `popularity` stays what Open Food Facts reports.

- **Consumer group `catalog`:** a new group starts at the topic's beginning; after
  that, from its committed offsets. An offset is committed only after the count's
  transaction, so a crash redelivers the event.
- **Each event once:** delivery is at least once, so the event's id goes into
  `processed_event` in the same transaction as the count, and an id seen before is
  skipped. Ids are kept 7 days (Kafka's default retention), then deleted hourly.
- **Skipped, with a warning:** a message that isn't a `FoodLogged`, and an event for a
  food the catalog doesn't have. They can't succeed later, and retrying them would stop
  the partition behind them.
- **Traced:** each event is a `process diary.food-logged` span in the trace of the
  diary request that logged the food (its context comes in the Kafka headers), with the
  outcome (`counted`, `duplicate`, …) as an attribute.
- **Off switch:** `EVENTS_ENABLED=false` (the default when unset) starts no consumer
  and needs no Kafka; counts stop growing, nothing else changes.

Health checks don't involve Kafka. Metrics:

| Metric (Prometheus)                  | What it shows                                                           |
| ------------------------------------ | ----------------------------------------------------------------------- |
| `events_processed_total{outcome}`    | messages handled, by outcome (`failed`: handling threw, it comes again) |
| `events_age_seconds`                 | how long after it was logged an event was counted (histogram)           |
| `kafka_consumer_group_lag_sum_ratio` | the group's lag, events not read yet, per topic                         |

The lag is read from Kafka by the collector in the `lgtm` container
([otelcol-kafka.yaml](../../../tools/observability/otelcol-kafka.yaml)), not by the
service: a consumer that stopped can't report how far behind it is. (`_ratio`: the
receiver gives offsets the unit `1`, which Prometheus names that way.) The same, by
hand:

```sh
docker compose exec kafka /opt/kafka/bin/kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --describe --group catalog
```

## Database access

Each role gets only what it needs ([tools/db/catalog.psql](../../../tools/db/catalog.psql)):

| Role               | Can                                        | Used by                    |
| ------------------ | ------------------------------------------ | -------------------------- |
| `catalog_migrator` | owns the database: create and alter tables | `prisma migrate`           |
| `catalog_app`      | read and write rows (no schema changes)    | the service and the import |
| `catalog_reader`   | read rows; its sessions start read-only    | people, in SQL clients     |

## Open Food Facts import

`node dist/main.js import-off <openfoodfacts-products.jsonl.gz>` reads the full
[Open Food Facts export](https://world.openfoodfacts.org/data) and brings the catalog up
to date with it. A full run reads about 2.1 million products in about 10 minutes and is
safe to repeat: a second run with the same file changes nothing.

```mermaid
flowchart TD
    dump[(JSONL dump, gzip<br/>~50 GB uncompressed)] -->|stream line by line| filter
    filter{"Worth parsing?<br/>has nutrition data,<br/>or already in the catalog"} -->|no| skip[skip]
    filter -->|yes| clean["Clean in TypeScript<br/>barcode → GTIN-14, names, kcal,<br/>nutrients, servings, countries"]
    clean -->|rejected| report[counted by reason<br/>in the report]
    clean -->|clean| copy["COPY into food_import<br/>(UNLOGGED staging table)"]
    copy --> brake{"Would it retire more than<br/>10% of active foods?"}
    brake -->|yes| abort[abort: the dump is<br/>probably incomplete]
    brake -->|no| merge
    subgraph merge [One transaction]
        upsert["Upsert into food<br/>new and changed only"] --> servings[Replace their servings]
        servings --> retire["Retire foods missing<br/>from the dump"]
    end
    merge --> truncate[TRUNCATE food_import]
```

### Steps

1. **Lock.** A Postgres advisory lock allows one import at a time. Postgres releases it
   when the connection ends, even after a crash.
2. **Stream and filter.** The dump is never loaded into memory. A cheap text check picks
   the lines worth a `JSON.parse`: products with a nutrition block, plus products already
   in the catalog. Nested objects also have `"code"` keys, so the check may let extra
   lines through, but never misses one.
3. **Clean** (`src/import/off-product.ts`, pure functions with unit tests). A product is
   rejected without a valid barcode, a name, or label energy (estimated energy doesn't
   count), or with implausible values (over 1000 kcal, or macros over 105 g per 100 g).
   Implausible single nutrients become NULL. Barcodes are stored as GTIN-14.
4. **Stage.** Clean rows go into `food_import` with `COPY`, Postgres's bulk-load
   protocol. The table is `UNLOGGED`: faster, and Postgres empties it after a crash,
   which is fine for disposable data.
5. **Safety brake.** Foods missing from the dump get retired. If that would be more than
   10% of the active catalog, the import stops: a truncated download must not wipe the
   catalog.
6. **Merge, in one transaction.** Upsert by `(source, source_ref)`: new foods are
   inserted, changed ones updated, unchanged ones skipped. Then their servings are
   replaced, and foods gone from the dump get `retired_at`. They're never deleted,
   because diary entries refer to them.
7. **Clean up.** `TRUNCATE food_import` frees the space at once (about 1 GB).

### Guarantees

| If…                                | then…                                                                    |
| ---------------------------------- | ------------------------------------------------------------------------ |
| the import runs twice              | the second run changes nothing (idempotent)                              |
| it crashes during the merge        | nothing changed: the transaction rolls back, readers saw the old catalog |
| Postgres itself crashes            | the same; the staging table is emptied on restart                        |
| a second import starts             | it fails fast: "Another import is running"                               |
| the dump is truncated              | the safety brake stops before retiring anything                          |
| a product disappears from the dump | it's retired, not deleted                                                |

### The report

Each run logs one `Import finished` line and a trace (spans `stage` and `merge`):

```json
{
  "read": 2117571,
  "parsed": 1411990,
  "staged": 1313028,
  "rejected": {
    "no_energy": 59140,
    "bad_barcode": 14105,
    "estimated_energy": 13601,
    "…": 0
  },
  "warnings": {
    "estimated_nutrient_dropped": 71040,
    "kcal_macros_mismatch": 64338,
    "…": 0
  },
  "inserted": 0,
  "updated": 0,
  "unchanged": 1313028,
  "retired": 0
}
```

Almost all of the time goes into reading and parsing the dump; the merge takes about a
minute.

### Known gaps

- The export doesn't contain every product Open Food Facts has. The
  [barcode lookup](#barcode-lookup) fetches missing ones live; the retire step only
  considers foods that came from an export (`from_dump`).
