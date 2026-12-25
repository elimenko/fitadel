# Tasks

## 1. Recent foods query in the diary

- [x] 1.1 Add `RecentFoodsService` in `apps/services/diary/src/day/` (registered in
      `DayModule`): the `DISTINCT ON` query from design.md as a bound `$queryRaw` that
      returns entry ids, then `findMany` by those ids, returned in the ids' order through
      the existing mapping to `Entry`. Verify: it compiles and `pnpm nx typecheck diary` passes.
- [x] 1.2 Integration tests in `diary.integration.ts` (`describe('recent foods')`), one per
      scenario of the spec's "Recent foods list", "Distinct foods", "Recency is when an
      entry was logged" and "Filter by meal" requirements, calling the service against
      the test database. Verify: `pnpm nx run diary:integration` passes, and a test fails
      when the `CASE` in the query is removed.
- [x] 1.3 Measure the query on 10,000 entries of one user (a test that seeds them in one
      `INSERT … SELECT generate_series`) and assert it answers in under 50 ms. Verify:
      the test passes; record the measured time in the commit message.

## 2. `GET /v1/recent-foods` endpoint

- [ ] 2.1 Add `RecentFoodsController` (`@Controller({ path: 'recent-foods', version: '1' })`)
      with a query DTO: optional `meal` (the diary's meals) and optional `limit` (integer
      1–50, default 20); the response `RecentFoodsDto` = `{ entries: EntryDto[] }`; bearer
      auth and the 400/401 problem responses like the other diary routes. Verify:
      `pnpm nx typecheck diary` and `pnpm nx lint diary` pass.
- [ ] 2.2 Integration tests over HTTP for the "Limit", "Logging a recent food again" and
      "Signed-in users only" requirements: default 20 of 25 foods, limit 51 and meal
      "brunch" rejected with 400, no token rejected with 401, an item's entry id copied
      with the copy endpoint moves that food to the top. Verify:
      `pnpm nx run diary:integration` passes.
- [ ] 2.3 Regenerate the OpenAPI document (`pnpm nx run diary:openapi`) and add the route
      to the API table in `apps/services/diary/README.md`, with a short "Recent foods"
      section on what counts as the same food and how to log one again. Verify: a second
      run of `diary:openapi` leaves `openapi.json` unchanged, as CI checks.

## 3. Checks

- [ ] 3.1 Run `pnpm nx affected -t lint test typecheck build`,
      `pnpm nx run diary:integration`, `pnpm exec openspec validate add-recent-foods --strict`,
      `node tools/docs/check-mermaid.mjs` and `pnpm exec prettier --check .`. Verify: all
      pass.
- [ ] 3.2 Run `openspec-verify-change add-recent-foods` and fix or record every finding.
      Verify: no unresolved critical findings.
