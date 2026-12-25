// PreToolUse: refuses what the repository's rules forbid, before it happens.
// - editing a secret file (.env, .env.*; .env.example is fine)
// - editing an accepted ADR, except marking it "Superseded by ADR-NNNN"
// - git add of a secret file or of learning-principles (local and not versioned)
// File changes made through Bash (sed -i, redirects) aren't seen here: the rules in
// AGENTS.md still apply to them.
import { existsSync, readFileSync } from 'node:fs';
import { basename } from 'node:path';
import { inRepo, readInput, refuse, root } from './input.mjs';

const isSecret = (path) =>
  /^\.env(\..+)?$/.test(basename(path)) && basename(path) !== '.env.example';

const { tool_name: tool, tool_input: input = {} } = await readInput();

if (tool === 'Bash') {
  const command = input.command ?? '';
  // One git add up to the end of its command: ;, &&, || or a new line
  for (const add of command.matchAll(/\bgit[ \t]+add\b([^;&|\n]*)/g)) {
    const paths = add[1]
      .split(/\s+/)
      .filter((word) => word && !word.startsWith('-'));
    if (paths.some((path) => isSecret(path.replace(/['"]/g, '')))) {
      refuse(
        'Refused: secret files (.env) are never committed. Commit a *.example template instead.',
      );
    }
    if (paths.some((path) => path.includes('learning-principles'))) {
      refuse(
        'Refused: learning-principles is local and never versioned (AGENTS.md).',
      );
    }
  }
  process.exit(0);
}

const file = input.file_path ?? input.notebook_path;
const path = file && inRepo(file);
if (!path) process.exit(0);

if (isSecret(path)) {
  refuse(
    `Refused: ${path} holds secrets. Ask the user to change it, or edit its .env.example.`,
  );
}

const adr = /^docs\/adr\/\d{4}-[^/]+\.md$/.test(path) && `${root}/${path}`;
if (
  adr &&
  existsSync(adr) &&
  /^- \*\*Status:\*\* Accepted/m.test(readFileSync(adr, 'utf8'))
) {
  const edits = input.edits ?? [input];
  const supersedes = (edit) =>
    tool !== 'Write' &&
    /\*\*Status:\*\* Accepted/.test(edit.old_string ?? '') &&
    /Superseded by ADR-\d{4}/.test(edit.new_string ?? '') &&
    !/\n/.test(`${edit.old_string}${edit.new_string}`);
  if (!edits.every(supersedes)) {
    refuse(
      `Refused: ${path} is an accepted ADR. Accepted ADRs are never edited: write a new ADR ` +
        'that supersedes it (new-adr skill); the only edit allowed here is its Status line.',
    );
  }
}
