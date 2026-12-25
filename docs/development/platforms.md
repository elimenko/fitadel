# Platform notes

Fitadel is developed on macOS and Windows, and CI runs on Linux. This page collects
what differs between them: set-up steps, known pitfalls, and the code that branches on
the platform. Keep it current: every change that behaves differently by OS updates it
(see the `platform-notes` skill).

The general set-up is the root README's "Setting up a new machine". This page covers
only what's specific to one OS.

## Set-up by OS

### macOS

- Node.js 24 through a version manager (`nvm`, `fnm`), then `corepack enable`.
- Docker Desktop for Apple Silicon. Every image in `compose.yaml` is multi-arch with
  arm64, so nothing runs emulated. Give it enough memory for Kafka and the Grafana
  stack (Settings → Resources).
- Nothing else is needed for symlinks or line endings.

### Windows

- Use **Git Bash** for the commands in the READMEs; PowerShell works for most, with the
  pitfalls below.
- **Symlinks:** the OpenSpec skills in `.claude/skills/openspec*` are symlinks. Before
  cloning, turn on Developer Mode (Settings → System → For developers) and run
  `git config --global core.symlinks true`. Without it git checks them out as plain
  text files and those skills don't load.
- **Docker Desktop on WSL 2:** `wsl --install --no-distribution` (Docker brings its own
  distribution). Limit its memory in `%UserProfile%\.wslconfig`, for example
  `memory=12GB`, then `wsl --shutdown` to apply.
- Line endings need nothing: `.gitattributes` forces LF in the working tree, except for
  `*.bat`, `*.cmd` and `*.ps1`.

### Linux

- Only CI so far (GitHub Actions, Ubuntu). Follow the macOS steps with your
  distribution's Docker Engine.

## Pitfalls

| OS      | Pitfall                                                                                                                                     | What to do                                           |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------- |
| Windows | Git Bash aliases `node` to `winpty node.exe` in interactive shells; inside `$(...)` winpty fails ("stdout is not a tty") and prints nothing | Call `node.exe` in scripts that capture output       |
| Windows | Git Bash rewrites arguments that look like `/paths`                                                                                         | Prefix the command with `MSYS_NO_PATHCONV=1`         |
| Windows | Windows PowerShell 5.1 pipes text to native programs as ASCII, so `ż` or `Ж` become `?`                                                     | Redirect files with Bash `<`, or `docker compose cp` |
| Windows | `curl` in Windows PowerShell 5.1 is an alias for `Invoke-WebRequest`                                                                        | Use `curl.exe`                                       |
| Windows | Child processes of `nx serve` or `migrate` can outlive a stopped task                                                                       | Find the process by its port and stop it by PID      |
| Windows | Node can't send SIGTERM to another process (it terminates it instead)                                                                       | The catalog's shutdown test runs on POSIX only       |
| Windows | Docker Desktop writes an IPv6 `host.docker.internal` that refuses connections                                                               | Envoy uses `dns_lookup_family: V4_PREFERRED`         |
| All     | `docker compose` reads `compose.yaml` from the current directory                                                                            | Run it from the repository root                      |

## Code that branches on the platform

| Where                                              | What differs                                                                                              |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `tools/fitadel-dev/src/credentials.ts`             | Token file in `%APPDATA%\fitadel-dev` on Windows, `$XDG_CONFIG_HOME` or `~/.config/fitadel-dev` elsewhere |
| `tools/fitadel-dev/src/credentials.spec.ts`        | File permission check (`0600`) skipped on Windows                                                         |
| `tools/fitadel-dev/src/oidc.ts`                    | Opens the browser with `cmd /c start`, `open` or `xdg-open`                                               |
| `apps/services/catalog/src/catalog.integration.ts` | The SIGTERM shutdown test is skipped on Windows                                                           |
| `.gitattributes`                                   | LF everywhere, CRLF for Windows scripts                                                                   |
| `.claude/skills/openspec*`                         | Symlinks (see Windows set-up)                                                                             |
| `tools/claude/hooks/check.mjs`                     | Starts `pnpm` through a shell on Windows, where it is a `.cmd` file                                       |
| `.claude/settings.json` (hooks)                    | Commands are run by a shell: Git Bash on Windows expands `$CLAUDE_PROJECT_DIR`                            |
