import { relative, resolve } from 'node:path';

/** The JSON Claude Code sends a hook on stdin */
export async function readInput() {
  let text = '';
  for await (const chunk of process.stdin) text += chunk;
  return JSON.parse(text || '{}');
}

/** The repository root: Claude Code sets CLAUDE_PROJECT_DIR for hooks */
export const root = resolve(process.env.CLAUDE_PROJECT_DIR ?? process.cwd());

/** A path relative to the repository, with forward slashes; null when outside it */
export function inRepo(file) {
  const path = relative(root, resolve(root, file)).replaceAll('\\', '/');
  return path.startsWith('../') || path === '..' ? null : path;
}

/** Exit code 2 refuses the tool call (PreToolUse) or the stop (Stop); stderr says why */
export function refuse(message) {
  process.stderr.write(`${message}\n`);
  process.exit(2);
}
