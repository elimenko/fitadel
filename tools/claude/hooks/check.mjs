// Stop: before Claude hands the turn back, formats the changed files, then lints and
// typechecks the projects they affect. A failure keeps Claude working on it; after 3
// failed attempts in a row it stops and leaves the failure to the user (the retry cap).
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { readInput, refuse, root } from './input.mjs';
import { formatFile } from './prettier-file.mjs';

const MAX_ATTEMPTS = 3;
const { session_id: session = 'unknown' } = await readInput();
const counter = join(tmpdir(), `fitadel-check-${session}`);

const git = (...args) =>
  spawnSync('git', args, { cwd: root, encoding: 'utf8' })
    .stdout.split('\n')
    .filter(Boolean);
// Changed and new files; deleted ones are skipped, since Nx can't read them
const files = [
  ...new Set([
    ...git('diff', '--name-only', 'HEAD'),
    ...git('ls-files', '--others', '--exclude-standard'),
  ]),
].filter((file) => existsSync(join(root, file)));
if (files.length === 0) process.exit(0);

// Edits made through the shell (sed, redirects, scripts) never reach the PostToolUse
// formatter, so every changed file is formatted here, before lint looks at it
for (const file of files) await formatFile(file);

// The files go on stdin: a long list could pass Windows' command-line limit.
// pnpm is a .cmd file on Windows, which only a shell can start.
const nx = spawnSync(
  'pnpm',
  [
    'nx',
    'affected',
    '-t',
    'lint',
    'typecheck',
    '--stdin',
    '--outputStyle=summary',
  ],
  {
    cwd: root,
    encoding: 'utf8',
    input: files.join('\n'),
    shell: process.platform === 'win32',
  },
);
if (nx.status === 0) {
  rmSync(counter, { force: true });
  process.exit(0);
}

const attempts =
  (existsSync(counter) ? Number(readFileSync(counter, 'utf8')) : 0) + 1;
const output = `${nx.stdout}${nx.stderr}`
  .trim()
  .split('\n')
  .slice(-40)
  .join('\n');
if (attempts >= MAX_ATTEMPTS) {
  // Let Claude stop, and show the user why: a systemMessage is shown, not sent to Claude
  rmSync(counter, { force: true });
  process.stdout.write(
    JSON.stringify({
      systemMessage: `Lint or typecheck still fails after ${attempts} attempts:\n${output}`,
    }),
  );
  process.exit(0);
}
writeFileSync(counter, String(attempts));
refuse(
  `Lint or typecheck fails for the uncommitted changes (attempt ${attempts} of ${MAX_ATTEMPTS}). ` +
    `Fix it before finishing, or tell the user why it can't be fixed:\n${output}`,
);
