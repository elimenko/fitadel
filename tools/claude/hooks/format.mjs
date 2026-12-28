// PostToolUse: formats a file right after Claude edits it, so format failures never
// reach CI. Edits made through the shell are formatted at the end of the turn instead
// (check.mjs).
import { formatFiles } from './format-files.mjs';
import { inRepo, readInput } from './input.mjs';

const { tool_input: input = {} } = await readInput();
const path = input.file_path && inRepo(input.file_path);
if (path) await formatFiles([path]);
