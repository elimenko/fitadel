# Design

## Context

The diary stores one row per entry in `diary_entry`: `user_id`, `date` (a calendar
date, the day the food belongs to), `meal`, the food's id for a catalog food or `null`
for a manual entry, the name, the values, and an id that is a UUIDv7, so ordering by id
is ordering by when an entry was logged. An index on `(user_id, date)` serves the day
view. Recent foods (`GET /v1/recent-foods`, spec `diary/recent-foods`) already groups
entries into distinct foods the way this change needs. The client always decides which
date "today" is; the service never converts dates (`calendar-date.ts`).

## Diagrams

Components: no new component or connection. The list is a new route on the diary,
reached through the gateway's existing `/api/diary/*` route, which already requires a
token. Entity-relationship: no table or relationship changes, and no new index (see
Decisions). State: no lifecycle. Logging an item again is the existing copy of entries,
unchanged (drawn in the recent-foods design, `archive/2026-12-25-add-recent-foods`).

Listing frequent foods:

```mermaid
sequenceDiagram
  autonumber
  participant C as Client
  participant G as Envoy gateway
  participant D as diary
  participant P as PostgreSQL (diary)

  C->>G: GET /api/diary/v1/frequent-foods?date=2026-12-25&meal=breakfast
  G->>G: verify the access token (JWKS)
  G->>D: GET /v1/frequent-foods?date=2026-12-25&meal=breakfast
  D->>D: verify the token, the user is its sub
  alt date missing or invalid, meal or limit invalid
    D-->>G: 400 problem details
    G-->>C: 400
  else valid
    D->>P: per food in the 90-day window: days, latest date, latest entry id (one query)
    P-->>D: up to limit rows (20 by default), most days first
    D->>P: those entries
    P-->>D: rows
    D-->>G: 200 foods (entry, days, lastLoggedOn), windowDays 90, minDays 2
    G-->>C: 200
  end
```

## Goals / Non-Goals

**Goals:**

- One query that counts, ranks and picks each food's entry, bounded by the window.
- A response that carries its own explanation: the count and date per food, the window
  and the minimum for the list.

**Non-Goals:**

- Precomputed counts.
- A shared module for recent and frequent foods beyond the grouping rule: the two
  queries differ in what they rank by.

## Decisions

### 1. Computed on read, in one grouped query

```sql
SELECT (array_agg(id ORDER BY date DESC, id DESC))[1] AS id,
       count(DISTINCT date) AS days,
       max(date) AS last_on
FROM diary_entry
WHERE user_id = $user
  AND date BETWEEN $end - 89 AND $end
  AND (food_id IS NOT NULL OR name IS NOT NULL)
  -- only with a meal: AND meal = $meal
GROUP BY food_id, CASE WHEN food_id IS NULL THEN name END
HAVING count(DISTINCT date) >= 2
ORDER BY days DESC, last_on DESC, id DESC
LIMIT $limit
```

The `GROUP BY` is recent foods' grouping: a catalog food by its id, whatever name it had
when logged; a manual entry by its exact name. `count(DISTINCT date)` makes several
entries on one day, in one meal or several, count once. `array_agg … [1]` picks the
entry with the latest date, then the one logged last. A second query loads those entries
(`findMany` by id, as recent foods does) and they are returned in the ids' order with
the shared `toEntry`. All values are bound parameters (`$queryRaw` tagged template).

Alternatives: a counts table kept up to date on every write would have to be keyed by
the window's end, which the client chooses, so it can't hold the answer ahead of time;
and it would add a write path to every entry change. `DISTINCT ON` plus a separate count
needs two scans of the window or a join, for the same result. Window functions can't
`count(DISTINCT …)` in PostgreSQL.

### 2. Its own endpoint and response

`GET /v1/frequent-foods?date=&meal=&limit=` answers
`{ foods: [{ entry, days, lastLoggedOn }], windowDays: 90, minDays: 2 }`. The entry is
the diary's `Entry`, so a client logs it again with the existing copy endpoint. Recent
foods answers a bare list of entries in another order; a `sort` parameter on it would
give one route two response shapes. `date` reuses `CalendarDateSchema`, `meal` and
`limit` the same schemas as recent foods (limit 1 to 50, 20 by default).

### 3. Window and minimum are fixed, and stated

90 days and 2 days are constants of the service, returned in every response. A client
can then say why a food is missing: it was logged on fewer than `minDays` days in the
last `windowDays`, or it ranks below the limit. Letting the client choose them is a
non-goal; the response shape already allows it later without a breaking change.

### 4. No new index

The query reads only the user's entries in the window through `(user_id, date)`:
about 900 rows for someone logging 10 entries a day. The integration test seeds 10,000
entries over three years and records the median time with and without a meal; a median
over 50 ms means adding an index before shipping, in this change.

## Security

- **Access control:** the route has no `@Public()`, so the global guard requires a
  token; the query is scoped by the token's user (`SignedInViewer`), and the entries are
  loaded again with the same user. A test has another user log the same food on more
  days and checks that the list holds only the user's own entry and count.
- **Authentication and tokens:** nothing new; the existing guard and issuer.
- **Input validation:** `date` is a calendar date (zod), `meal` one of four values,
  `limit` a whole number from 1 to 50; invalid values are 400 problem details.
- **Injection:** one `$queryRaw` tagged template; every value bound.
- **API behavior:** problem details for 400 and 401, documented in the OpenAPI document;
  work is bounded by the window and the limit.
- **Errors and logging:** no new logging; errors carry no SQL or internals.
- **Data protection:** nothing new is stored; the date is a calendar date in the query
  string, which identifies no one.
- **Configuration and secrets:** none.
- **Communication between services:** none; no catalog or Kafka call.
- **Cryptography:** not applicable.

## Risks / Trade-offs

- [Brand variants count apart: two oat products, or oats logged once manually, each
  have their own days] → Documented as a non-goal and in the README; merging needs a
  catalog change.
- [A fixed 90-day window doesn't suit every user] → Stated in the response, so it is
  visible; can become a parameter later without breaking clients.
- [The timing threshold could be flaky on a slow CI runner] → Median of 5 runs after a
  warm-up, as in recent foods; the threshold is ten times the expected time.
- [`array_agg` builds an array per food] → Bounded by the window: tens of entries per
  food.
