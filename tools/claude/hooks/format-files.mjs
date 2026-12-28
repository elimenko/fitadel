import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import * as prettier from 'prettier';
import { root } from './input.mjs';

/**
 * Formats files of the repository in place: Dart with `dart format`, the rest with
 * Prettier. Leaves alone files that are gone or don't parse yet (mid-edit): lint and
 * typecheck report real errors.
 */
export async function formatFiles(paths) {
  const files = paths.filter((path) => existsSync(`${root}/${path}`));
  const dart = files.filter((path) => path.endsWith('.dart'));
  // One call for all: starting Dart takes longer than formatting. It's a .bat file on
  // Windows, which only a shell can start. Without Flutter installed, nothing happens.
  if (dart.length > 0)
    spawnSync('dart', ['format', ...dart], {
      cwd: root,
      shell: process.platform === 'win32',
    });
  for (const path of files) await formatWithPrettier(`${root}/${path}`);
}

/** Skips files that are ignored (.gitignore, .prettierignore) or of an unknown type */
async function formatWithPrettier(file) {
  const info = await prettier.getFileInfo(file, {
    ignorePath: [`${root}/.gitignore`, `${root}/.prettierignore`],
  });
  if (info.ignored || !info.inferredParser) return;
  try {
    const source = readFileSync(file, 'utf8');
    const options = (await prettier.resolveConfig(file)) ?? {};
    const formatted = await prettier.format(source, {
      ...options,
      filepath: file,
    });
    if (formatted !== source) writeFileSync(file, formatted);
  } catch {
    // Doesn't parse
  }
}
