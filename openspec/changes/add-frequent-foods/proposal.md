# Proposal

## Why

Recent foods (`GET /v1/recent-foods`) puts what a user logged lately one step away, but
a staple eaten every few days sinks below whatever was logged since. The foods a user
logs most often are the other half of logging quickly.

Lists like this often fail in one way: a food the user eats all the time is missing,
and nothing says why. All-time counts keep old habits on top, short windows make weekly
foods come and go, counting entries lets one heavy day outweigh a daily habit, and a
list split by meal divides a food's count between meals. This change counts in a way a
user can predict, and every response says the rule it applied.

Roadmap: Phase 4's second change through the workflow, the first under its guardrails
(security section, change reviewer). The feature extends Phase 3's food diary.

## What Changes

- New endpoint in the diary service, `GET /v1/frequent-foods`: the foods the user logged
  on the most days, most days first.
  - Frequency is the number of distinct diary days a food was logged on, within a
    window that ends on a date the client sends (`date`, required). A food logged twice
    on one day, or in two meals of one day, counts that day once.
  - Distinct foods as in recent foods: catalog foods by food, manual entries by their
    exact name; manual entries without a name are left out.
  - Optional `meal` filter: counts only the days the food was logged in that meal.
  - Optional `limit`: 20 by default, at most 50.
  - Each item is the food's latest entry in the window, with the number of days it was
    logged on (`days`) and its latest date (`lastLoggedOn`). The response also states
    the window and the minimum, so a client can explain why a food isn't listed.
- Logging an item again uses the existing copy endpoint,
  `POST /v1/days/{date}/entries/copies`, with the item's entry id, as for recent foods.
- Non-goals:
  - Counting brand variants of a food (two catalog foods, or a catalog food and a manual
    entry) as one food: that needs the catalog to say which foods are the same.
  - A window or minimum the client chooses.
  - Hiding a food from the list.
  - UI: the web app comes in Phase 5.

## Assumptions

Choices made while writing this change, beyond what was agreed in explore; confirmed in
review:

- The window ends on a required `date` query parameter, because the client decides
  which date "today" is everywhere in the diary; entries dated after it aren't counted
  (spec: Counting window).
- The window is the 90 days ending on `date`, both included (spec: Counting window).
- A food is listed only when it was logged on at least 2 days in the window
  (spec: Minimum days).
- `limit` is 1 to 50, 20 by default, as in recent foods (spec: Limit).
- An item's entry is the one with the latest date in the window, and of those the last
  logged; with `meal`, the latest in that meal (spec: An item's entry; Filter by meal).
- Foods with the same number of days are ordered by latest date, then by the one logged
  last (spec: Order).
- The list is computed on read with the existing `(user_id, date)` index and no new
  table (design.md, Decisions).

## Capabilities

### New Capabilities

- `diary/frequent-foods`: the list of foods a user logged on the most days within a
  window, optionally per meal, with the reason each is listed, for logging them again.

### Modified Capabilities

None. Recent foods and copying entries are used as they are.

## Impact

- `apps/services/diary`: a new controller and query, its OpenAPI document
  (`openapi.json`), README, integration tests.
- Gateway: none. `/api/diary/*` already routes to the diary and requires a token.
- Database: none planned; see design.md for the query and the index it uses.
- Catalog, Kafka, other services: none.
