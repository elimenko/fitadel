// PostToolUse: formats a file with Prettier right after Claude edits it, so format
// failures never reach CI. Edits made through the shell are formatted at the end of
// the turn instead (check.mjs).
import { inRepo, readInput } from './input.mjs';
import { formatFile } from './prettier-file.mjs';

const { tool_input: input = {} } = await readInput();
const path = input.file_path && inRepo(input.file_path);
if (path) await formatFile(path);
