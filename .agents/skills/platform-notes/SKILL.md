---
name: platform-notes
description: Keep docs/development/platforms.md current when a change behaves differently on macOS, Windows or Linux. Use when code branches on process.platform, uses OS paths, shells, symlinks, line endings, signals, native binaries or Docker Desktop specifics; when a set-up step differs by OS; or when an OS-specific pitfall is found, e.g. "this doesn't work on Windows", "add a Windows note".
---

# Platform notes

`docs/development/platforms.md` is the one place that lists what differs by OS. It
exists so that moving to another machine, or onboarding someone, needs no archaeology.

## 1. Recognize a platform-specific change

Any of these, in code, scripts, config or docs:

- `process.platform`, `os.homedir()`, `%APPDATA%`, `XDG_*`, path separators, drive letters
- shell differences: Git Bash, PowerShell, zsh, `winpty`, quoting, `MSYS_NO_PATHCONV`
- symlinks, file permissions, line endings, case-sensitive file names
- signals and process handling (SIGTERM, child processes)
- native binaries, CPU architecture (arm64, x64), Docker Desktop and WSL behavior
- a set-up step that only one OS needs

## 2. Update the page in the same change

- **Set-up by OS:** a new or changed step for one OS.
- **Pitfalls:** a row with the OS, the symptom as someone would notice it, and what to do.
- **Code that branches on the platform:** a row for each new file that branches, or
  remove the row when the branch goes away.

Write for someone setting up the other machine months later: the symptom first, then
the fix. Keep generic advice out; only what this repository hits.

## 3. Check the rest

- If the root README's "Setting up a new machine" changes, keep its steps generic and
  link to the page for OS-specific detail.
- Run `pnpm exec prettier --write docs/development/platforms.md` (it aligns the tables).
- In an OpenSpec change, add a task for the update to `tasks.md`.
