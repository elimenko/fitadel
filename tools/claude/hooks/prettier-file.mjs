import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import * as prettier from 'prettier';
import { root } from './input.mjs';

/**
 * Formats one file of the repository in place with Prettier. Leaves alone files that
 * are gone, ignored (.gitignore, .prettierignore), of a type Prettier doesn't know, or
 * that don't parse yet (mid-edit): lint and typecheck report real errors.
 * Returns whether the file changed.
 */
export async function formatFile(path) {
  const file = `${root}/${path}`;
  if (!existsSync(file)) return false;
  const info = await prettier.getFileInfo(file, {
    ignorePath: [`${root}/.gitignore`, `${root}/.prettierignore`],
  });
  if (info.ignored || !info.inferredParser) return false;
  try {
    const source = readFileSync(file, 'utf8');
    const options = (await prettier.resolveConfig(file)) ?? {};
    const formatted = await prettier.format(source, {
      ...options,
      filepath: file,
    });
    if (formatted === source) return false;
    writeFileSync(file, formatted);
    return true;
  } catch {
    return false;
  }
}
