// PostToolUse: formats a file with Prettier right after Claude edits it, so format
// failures never reach CI. Files Prettier ignores or can't parse are left alone:
// lint and typecheck at the end of the turn report real errors.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import * as prettier from 'prettier';
import { inRepo, readInput, root } from './input.mjs';

const { tool_input: input = {} } = await readInput();
const path = input.file_path && inRepo(input.file_path);
const file = path && `${root}/${path}`;
if (!file || !existsSync(file)) process.exit(0);

const info = await prettier.getFileInfo(file, {
  ignorePath: [`${root}/.gitignore`, `${root}/.prettierignore`],
});
if (info.ignored || !info.inferredParser) process.exit(0);

try {
  const source = readFileSync(file, 'utf8');
  const options = (await prettier.resolveConfig(file)) ?? {};
  const formatted = await prettier.format(source, {
    ...options,
    filepath: file,
  });
  if (formatted !== source) writeFileSync(file, formatted);
} catch {
  // A syntax error mid-edit: nothing to format yet
}
