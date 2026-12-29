# Fitadel: agent guide

Calorie tracker for web and Android, built as an Nx monorepo. See `README.md` for the
overview and `docs/roadmap.md` for the plan.

## Working agreement

If `learning-principles/README.md` exists, read it before starting work and follow it.
It defines how changes are proposed and approved in this repository. The folder is
local and intentionally not versioned: never commit, quote or summarize its content in
versioned files, commit messages or pull requests.

## Commands

- Install: `pnpm install` (Node 24, pnpm 12); for the app also `flutter pub get`, in the
  repository root (Flutter at the version in `pubspec.yaml`)
- Run tasks through Nx: `pnpm nx <target> <project>`, `pnpm nx affected -t lint test build`
- Inspect: `pnpm nx show projects`, `pnpm nx graph`
- After adding a dependency between projects: `pnpm nx sync`
- Format: `pnpm exec prettier --write <files>`, Dart with `dart format <files>`
- Local infrastructure: `docker compose up -d` / `docker compose down` (needs `.env`,
  copied from `.env.example`)

## Repository layout

- `apps/services/*`: deployable applications
- `apps/clients/app`: the Flutter app; `apps/clients/widgetbook`: the playground with its
  components and their approved pictures
- `libs/clients/*`: Dart packages of the app; `libs/services/*`: libraries of the services;
  `libs/shared/*`: what both sides use. A library is called like its folder.
- `docs/adr`: architecture decision records; `docs/roadmap.md`: phases
- `docs/architecture`: architecture docs; `overview.md` is the system diagram that changes
  start from (`architecture-diagrams` skill)

## Conventions

- Conventional Commits: `type(scope): subject`. The scope is the Nx project name;
  omit it for repository-wide changes.
- Significant decisions get an ADR before work depends on them (see
  `docs/adr/README.md`). Accepted ADRs are never edited, only superseded.
- TypeScript uses `moduleResolution: bundler` (ADR-0003). Relative imports are
  extensionless. Check that generated projects don't override it.
- Every folder with a `pubspec.yaml` is an Nx project through `tools/nx/dart-plugin.mjs`;
  a new Dart package is also listed under `workspace` in the root `pubspec.yaml`.
- Colours, text styles and distances in the app come from the design system
  (`libs/clients/design-system`), never as raw values. A new component, or a new state of one,
  gets a use case in the playground, which also gives it approved pictures.
- When adding an Nx plugin, set its generator defaults in `nx.json`: ESLint and Jest.
- Dependencies with install scripts must be reviewed and approved in
  `pnpm-workspace.yaml` (`allowBuilds`).
- An ADR is committed only after the user has approved its text, even when the
  decision was agreed earlier.
- A change that behaves differently on macOS, Windows or Linux updates
  `docs/development/platforms.md` in the same change (`platform-notes` skill).

## Claude Code hooks

`.claude/settings.json` runs the scripts in `tools/claude/hooks`:

- before a tool call (`guard.mjs`): refuses edits to `.env` files and accepted ADRs (only
  their Status line may change, to supersede them), and staging `.env` files or the
  local learning folder with git;
- after an edit (`format.mjs`): formats the file, with Prettier or `dart format`;
- at the end of a turn (`check.mjs`): formats every uncommitted changed file, then lints
  and typechecks the projects they affect, and keeps the turn going while that fails,
  for up to 3 attempts.

The guard doesn't see changes made through the shell (`sed -i`, redirects); its rules
still apply to them.

## Changes with OpenSpec

Changes to behavior go through OpenSpec ([ADR-0014](docs/adr/0014-spec-driven-development-with-openspec.md)):
`openspec-explore` → `openspec-propose` → review → `openspec-apply-change` →
`openspec-verify-change` → `openspec-archive-change`. `openspec/config.yaml` holds the rules
for writing artifacts. Fixes with no behavior change (typos, dependency bumps, tooling)
need no change.

- `openspec/specs/` describes current behavior; a change carries deltas until archived.
- Decisions local to a change go in its `design.md`; decisions that are expensive to
  reverse get an ADR, linked from the design.
- A change's artifacts (proposal, specs, prototype, design, tasks) stay uncommitted until
  the user has reviewed them; the same goes for later revisions of them.
- Run the CLI through pnpm: `pnpm exec openspec <command>`.

## Boundaries

- Never commit secrets (`.env`, keys, kubeconfigs, Terraform state). Commit `*.example`
  templates instead.
- Never create billable cloud resources without stating the cost and the teardown
  command first.
- Never push, force-push or rewrite history without explicit approval.

<!-- nx configuration start-->
<!-- Leave the start & end comments to automatically receive updates. -->

# General Guidelines for working with Nx

- For navigating/exploring the workspace, invoke the `nx-workspace` skill first - it has patterns for querying projects, targets, and dependencies
- When running tasks (for example build, lint, test, e2e, etc.), always prefer running the task through `nx` (i.e. `nx run`, `nx run-many`, `nx affected`) instead of using the underlying tooling directly
- Prefix nx commands with the workspace's package manager (e.g., `pnpm nx build`, `npm exec nx test`) - avoids using globally installed CLI
- You have access to the Nx MCP server and its tools, use them to help the user
- For Nx plugin best practices, check `node_modules/@nx/<plugin>/PLUGIN.md`. Not all plugins have this file - proceed without it if unavailable.
- NEVER guess CLI flags - always check nx_docs or `--help` first when unsure

## Scaffolding & Generators

- For scaffolding tasks (creating apps, libs, project structure, setup), ALWAYS invoke the `nx-generate` skill FIRST before exploring or calling MCP tools

## When to use nx_docs

- USE for: advanced config options, unfamiliar flags, migration guides, plugin configuration, edge cases
- DON'T USE for: basic generator syntax (`nx g @nx/react:app`), standard commands, things you already know
- The `nx-generate` skill handles generator discovery internally - don't call nx_docs just to look up generator syntax

<!-- nx configuration end-->
