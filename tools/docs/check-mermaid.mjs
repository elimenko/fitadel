// Parses every Mermaid diagram in the repository's Markdown files and reports the ones
// that wouldn't render. Uses Mermaid's own parser in Node: no browser needed.
// Usage: node tools/docs/check-mermaid.mjs [file.md ...]   (no arguments: all Markdown)
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import mermaid from 'mermaid';

mermaid.initialize({ startOnLoad: false });

const files =
  process.argv.length > 2
    ? process.argv.slice(2)
    : execFileSync(
        'git',
        ['ls-files', '--cached', '--others', '--exclude-standard', '*.md'],
        {
          encoding: 'utf8',
        },
      )
        .split('\n')
        // Tracked files deleted in the working tree are still listed until committed
        .filter((file) => file && existsSync(file));

/** Finds each ```mermaid block and the line its first diagram line is on */
function diagrams(text) {
  const found = [];
  const lines = text.split('\n');
  for (let i = 0; i < lines.length; i++) {
    if (!/^\s*```mermaid\s*$/.test(lines[i])) continue;
    const start = i + 1;
    let end = start;
    while (end < lines.length && !/^\s*```\s*$/.test(lines[end])) end++;
    found.push({ line: start + 1, source: lines.slice(start, end).join('\n') });
    i = end;
  }
  return found;
}

let checked = 0;
let failed = 0;
for (const file of files) {
  for (const { line, source } of diagrams(readFileSync(file, 'utf8'))) {
    checked++;
    try {
      await mermaid.parse(source);
    } catch (error) {
      failed++;
      const message = String(error?.message ?? error).split('\n')[0];
      console.error(`${file}:${line}: ${message}`);
    }
  }
}

console.log(`Mermaid: ${checked} diagrams checked, ${failed} with errors`);
process.exit(failed ? 1 : 0);
