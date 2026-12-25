# Proposal

## Why

Most of what people log repeats: the same breakfast, the same snack, the same few
homemade meals. Today, logging a food again means searching the catalog or scanning
its barcode again; the only shortcut is copying a whole day. A list of the foods a user
logged recently, each ready to log again in one step, removes most of that work.

Roadmap: the pilot change of Phase 4 (spec-driven development). The feature itself
extends Phase 3's food diary.

## What Changes

- New endpoint in the diary service, `GET /v1/recent-foods`: the user's recently logged
  foods, newest first, each as its latest diary entry.
  - Distinct foods: catalog foods by food, manual entries by their exact name.
  - Optional `meal` filter: only what the user logged in that meal.
  - Optional `limit`: 20 by default, at most 50. No time window.
- Logging an item again uses the existing copy endpoint,
  `POST /v1/days/{date}/entries/copies`, with the item's entry id. The new entry keeps
  the amount and values of that entry. No new write path.
- Non-goals:
  - Most frequently logged foods: a later change, which must make clear why a food is or
    isn't in that list.
  - Hiding a food from the list.
  - Fresh catalog values when logging again.
  - UI: the web app comes in Phase 5.

## Assumptions

Choices made while writing this change, beyond what was agreed before it; confirmed in
review:

- Manual entries without a name are left out: there is nothing to group them by
  (spec: Distinct foods).
- Manual entries match by exact, case-sensitive name: "Homemade soup" and
  "homemade soup" are two items (spec: Distinct foods).
- Recency is when an entry was logged, not the diary day it belongs to; editing an entry
  doesn't move it (spec: Recency is when an entry was logged).
- The meal filter considers only entries in that meal, so a food eaten at breakfast and
  later at dinner stays in the breakfast list with its breakfast entry (spec: Filter by
  meal).
- The response reuses the diary's entry shape, `{ "entries": [...] }`, at
  `GET /v1/recent-foods`; the list is computed on read with no new table or index
  (design.md, Decisions 1–4).

## Capabilities

### New Capabilities

- `diary/recent-foods`: the list of foods a user logged recently, distinct and newest
  first, optionally per meal, for logging them again.

### Modified Capabilities

None. Copying entries is used as it is, and it has no spec yet.

## Impact

- `apps/services/diary`: a new controller and query, its OpenAPI document
  (`openapi.json`), unit and integration tests.
- Gateway: none. `/api/diary/*` already routes to the diary and requires a token.
- Database: none planned; see design.md for the query and its index.
- Catalog, Kafka, other services: none.
