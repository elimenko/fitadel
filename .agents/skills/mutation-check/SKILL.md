---
name: mutation-check
description: Check that tests would catch a bug, by putting deliberate one-line bugs (mutations) into the code one at a time and confirming a named test fails for each. Use when a task's Verify asks for mutations, after writing tests for a rule that lives in one expression (a condition, grouping, boundary, scope), or when asked "would the tests catch this?", "mutation test", "do these tests prove anything?".
---

# Mutation check

A passing test shows the code works for the cases tested; it doesn't show the test
would notice a bug. A mutation is a deliberate one-line bug: if the test meant to guard
that rule fails, the mutation is killed and the test proves something. If everything
still passes, the mutation survived: strengthen the test, not the code.

Mutations are never committed. They exist for one test run.

## 1. Choose the mutations

One per rule that lives in a single expression, taken from the spec or the task:

| Rule kind           | Typical mutation                                                |
| ------------------- | --------------------------------------------------------------- |
| scope (whose data)  | remove the `user_id = …` condition                              |
| grouping / identity | group by a different key (`name` instead of the id)             |
| counting            | `count(*)` instead of `count(DISTINCT …)`                       |
| boundary            | move a limit or window edge by one (`- 89` → `- 88`)            |
| condition           | flip `>=` to `>`, drop a `NOT`, drop parentheses around an `OR` |

For each, write down the test it must fail. A mutation with no named test is a guess.

## 2. Run them

The loop is easy to get subtly wrong; follow it exactly.

1. **Back up** every file you will mutate to the scratchpad: `cp <file> <scratchpad>/`.
   Don't rely on `git checkout`: it can't restore a new, untracked file, and then the
   mutations silently pile up.
2. **Baseline:** run the tests on the unchanged code. They must all pass, or the results
   below mean nothing.
3. For each mutation, **one at a time**:
   - apply it with an exact replacement that must match once (fail loudly otherwise);
   - run only the tests concerned, without the cache:

     ```bash
     pnpm nx run <project>:integration --skip-nx-cache -- -t '<describe name>'
     ```

   - record the count and the names of the failing tests;
   - **restore** from the backup.
4. **Confirm the restore:** `cmp <backup> <file>` for every file, then `git status`.

## 3. Report

A table: mutation, the test it had to fail, the tests that did fail, killed or survived.

- **Killed by the named test:** done.
- **Killed only by other tests:** fine, but say so; the named test may not test what it
  claims.
- **Survived:** a real bug like it would go unnoticed. Strengthen or add the test (often:
  set up the data so the bug changes the result, e.g. another user logging the same
  food later), then run that mutation again.

Put the result in the commit message of the group the tests belong to.
