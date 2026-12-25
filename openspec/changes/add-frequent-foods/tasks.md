# Tasks

## 1. Frequent foods query in the diary

- [x] 1.1 Add `FrequentFoodsService` in `apps/services/diary/src/day/` (registered in
      `DayModule`): the grouped query from design.md, Decision 1, as a bound `$queryRaw`
      returning entry id, days and latest date per food, with the window (90 days) and
      minimum (2 days) as exported constants; then `findMany` by those ids, returned in
      the ids' order through `toEntry`. Verify: `pnpm nx typecheck diary` passes.
- [x] 1.2 Integration tests in `diary.integration.ts` (`describe('frequent foods')`), one
      per scenario of the requirements "Frequent foods list", "An item's entry",
      "Distinct foods", "Days are counted, not entries", "Counting window" (except the
      invalid date), "Minimum days", "Order" and "Filter by meal" (except the unknown
      meal), calling the service. Verify: `pnpm nx run diary:integration` passes, and a
      test fails for each of these mutations, put back afterwards: `count(*)` instead of
      `count(DISTINCT date)`; `GROUP BY food_id, name`; no `user_id` condition in the
      query; the window's start one day later.
- [x] 1.3 Measure on 10,000 entries of one user over three years (seeded in one
      `INSERT … SELECT generate_series`): the median of 5 runs after a warm-up, with no
      meal and with one, each under 50 ms. Verify: the test passes; record both times
      in the commit message.

## 2. `GET /v1/frequent-foods` endpoint

- [x] 2.1 Add `FrequentFoodsController` (path `frequent-foods`, version 1) with a query
      DTO: required `date` (`CalendarDateSchema`), optional `meal` and `limit` (as
      recent foods); the response `FrequentFoodsDto` is
      `{ foods: [{ entry, days, lastLoggedOn }], windowDays, minDays }`; bearer auth and
      the 400/401 problem responses. Verify: `pnpm nx typecheck diary` and
      `pnpm nx lint diary` pass.
- [x] 2.2 Integration tests over HTTP for "Counting window" (missing date, 2026-02-30),
      "Filter by meal" (unknown meal names the allowed meals), "Limit", "Logging a
      frequent food again" and "Signed-in users only", plus the response's `windowDays`
      and `minDays`. Verify: `pnpm nx run diary:integration` passes.
- [x] 2.3 Regenerate the OpenAPI document (`diary:openapi`) and add the route to the API
      table in `apps/services/diary/README.md`, with a short "Frequent foods" section:
      what counts, the window and the minimum, why a food may be missing (brand
      variants, below the minimum or the limit), and how to log one again. Verify: a
      second run of `diary:openapi` leaves `openapi.json` unchanged.

## 3. Checks and review

- [ ] 3.1 Run `pnpm nx affected -t lint test typecheck build`,
      `pnpm nx run diary:integration`,
      `pnpm exec openspec validate add-frequent-foods --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all
      pass.
- [ ] 3.2 Run `openspec-verify-change add-frequent-foods` and ask the change-reviewer
      subagent to review `add-frequent-foods`; fix or record every finding. Verify: no
      unresolved blocker or critical finding.
