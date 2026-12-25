# ADR-0014: Use spec-driven development with OpenSpec

- **Status:** Accepted
- **Date:** 2026-12-25

## Context

Most of Fitadel's code is written by an AI coding agent working from a conversation.
What was intended, and why, lives in that conversation and is gone after `/clear`.
The code records what the system does, not what it was meant to do. ADRs record big
decisions, but not the behavior a feature must have or the plan for building it. Two
problems follow:

- **No agreed contract before code.** Requirements and edge cases are settled in chat,
  so a reviewer can't check the code against them, and neither can the agent.
- **No current description of behavior.** To learn what the catalog or the diary
  guarantees today, someone reads the code or the history.

Spec-driven development makes a written spec the starting point of each change. It's
decided now because the next phases (web, infrastructure, the AI assistant, Android)
add a lot of behavior, and the AI software factory (Phase 9) needs agents to work from
written changes.

## Considered options

1. **OpenSpec** (2.x): each change is a folder with a proposal, delta specs, a design
   and tasks; archiving merges the deltas into living specs (`openspec/specs/`).
   Pros: lightweight, works with any agent through skills, customizable through
   `config.yaml` and forked schemas, specs stay current. Cons: young and fast-moving
   (2.0 replaced its commands with skills); a forked schema stops getting upstream
   improvements; a review step for every behavior change.
2. **Spec Kit** (GitHub): constitution, specify, plan, tasks, implement.
   Pros: thorough, widely known. Cons: heavier, with rigid phase gates and a Python
   CLI; specs belong to a feature branch rather than staying current.
3. **No new tool:** ADRs plus a plan in the pull request description.
   Pros: nothing to learn or maintain. Cons: neither problem above is solved; plans in
   PR descriptions aren't kept current or checked against the code.

## Decision

We will use **OpenSpec**, because it keeps a current spec of the system with little
ceremony and can be shaped to our workflow. It is also chosen deliberately to learn a
spec-driven workflow that teams use in practice.

- **Pinned** as a devDependency (`@fission-ai/openspec`, exact version), run with
  `pnpm exec openspec`. Upgrades are deliberate: bump, `openspec update`, review the
  regenerated skills.
- **Skills in the repository** (`--scope project`): `.agents/skills/` with links in
  `.claude/skills/`, versioned like our own skills. Generated skills are not edited by
  hand; customization goes into `openspec/config.yaml` and our own schema.
- **Workflows:** the core set (explore, propose, apply, update, sync, archive) plus
  verify, which checks an implementation against its change before archiving. Claude
  Code is the only configured agent.
- **Specs grow from changes.** Existing behavior is not back-filled up front. When a
  change touches a capability that has no spec yet, the change writes its spec.
- **Telemetry off** on every machine (`openspec config set telemetry.enabled false`).

## Consequences

**Positive**

- Each behavior change is agreed in writing before code, and `verify` checks the code
  against it.
- `openspec/specs/` becomes the current description of behavior, capability by
  capability.
- Designs, tasks and specs live next to the code and are reviewed in the same pull
  request.

**Negative**

- Overhead for small changes; fixes with no behavior change skip OpenSpec.
- Specs only cover what changes, so for a while most existing behavior has no spec.
- Keeping specs current takes discipline: a change archived with wrong deltas leaves
  wrong specs.
- `.claude/skills/openspec*` are symlinks; on Windows they need `core.symlinks` and
  Developer Mode.

**Follow-ups**

- A project schema forked from `spec-driven`: diagrams in every design, a prototype
  artifact for UI changes, security and test rules.
- A pilot change through the whole workflow, then agent guardrails (hooks, review
  agents) around it.
