---
name: ship-step
description: Push a finished branch, open its pull request, wait for CI, rebase-merge it and clean up, only after the user approved pushing. Use when the user says "push and merge", "open a PR and merge it once it builds" for a branch whose work is committed.
---

# Ship a step

Pushing is outward-facing: do it only after the user said so for this branch. Approval
for one branch doesn't carry over to the next.

## 1. Before pushing

- `git status` is clean and `git log --oneline main..HEAD` shows the commits you mean to
  ship, each a Conventional Commit (`type(scope): subject`, scope = Nx project).
- The checks the work called for have passed locally.
- Run `git push -u origin <branch>` as its own command, never chained with a commit.

## 2. The pull request

- Title: a Conventional Commit too. With a squash merge it becomes the commit on
  `main`, and CI checks it.
- Body: what changed and why, links to the spec or change if any, what was verified.
  End with the attribution line the session asks for.
- `gh pr create --base main --head <branch> --title … --body …`

## 3. CI

`gh pr checks <number> --watch --interval 20`. If a check fails, read its log
(`gh run view <run> --log-failed`), fix it with a new commit, push, and watch again.
After 3 failed attempts at the same failure, stop and tell the user.

## 4. Merge, then confirm

- `gh pr merge <number> --rebase` (the repository allows rebase or squash, not merge
  commits, and deletes the remote branch).
- **Confirm before anything else:** `gh pr view <number> --json state -q .state` must
  print `MERGED`. Never chain cleanup after the merge command: a merge can fail while
  GitHub recomputes mergeability (after an edit to the PR, for example), and then
  cleanup would run on an unmerged branch. If it isn't merged, run the merge once more,
  then check again.

## 5. Clean up

- `git switch main && git pull --ff-only`
- `git branch -d <branch>`, never `-D`: `-d` refuses a branch that isn't merged,
  which is the last safety net.
- Update the local notes the working agreement asks for, if any.

## 6. Report

The PR link, the checks and their result, the commit `main` is at now, and anything
that went differently from this list.
