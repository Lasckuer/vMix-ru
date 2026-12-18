#!/usr/bin/env node
/**
 * vMix RU — Future Version Sync & Merge Utility
 *
 * Usage:
 *   node scripts/sync-update.mjs <path-to-new-vmix-en-or-ru.txt> [--write]
 *
 * Reads a fresh language file from a newer vMix release (e.g. vMix 29),
 * preserves all matching high-quality translations from languages/ru.txt,
 * and reports any newly added or changed English strings that need review.
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const currentPath = path.join(rootDir, 'languages', 'ru.txt');

const args = process.argv.slice(2);
const writeMode = args.includes('--write');
const incomingPath = args.find((a) => !a.startsWith('--'));

if (!incomingPath) {
  console.error('Usage: node scripts/sync-update.mjs <path-to-new-vmix-file.txt> [--write]');
  process.exit(1);
}

function parseLangFile(filePath) {
  const raw = fs.readFileSync(filePath, 'utf8').replace(/^\uFEFF/, '');
  return raw
    .split(/\r?\n/)
    .filter((l) => l.length > 0)
    .map((line, idx) => {
      const parts = line.split('\t');
      if (parts.length !== 3) {
        throw new Error(`${filePath}:${idx + 1}: expected 3 tab-separated columns`);
      }
      return { key: parts[0], en: parts[1], tr: parts[2] };
    });
}

const current = parseLangFile(currentPath);
const incoming = parseLangFile(path.resolve(incomingPath));

// Build lookup by exact (key + "\0" + en), and fallback by key
const byPair = new Map();
const byKey = new Map();
for (const row of current) {
  const pair = `${row.key}\0${row.en}`;
  if (!byPair.has(pair)) byPair.set(pair, row.tr);
  if (!byKey.has(row.key)) byKey.set(row.key, row);
}

let reused = 0;
const changedEn = [];
const added = [];
const mergedLines = [];

for (let i = 0; i < incoming.length; i++) {
  const row = incoming[i];
  const pair = `${row.key}\0${row.en}`;
  if (byPair.has(pair)) {
    reused++;
    mergedLines.push(`${row.key}\t${row.en}\t${byPair.get(pair)}`);
  } else if (byKey.has(row.key)) {
    changedEn.push({ line: i + 1, key: row.key, oldEn: byKey.get(row.key).en, newEn: row.en });
    mergedLines.push(`${row.key}\t${row.en}\t${row.tr}`);
  } else {
    added.push({ line: i + 1, key: row.key, en: row.en, fallback: row.tr });
    mergedLines.push(`${row.key}\t${row.en}\t${row.tr}`);
  }
}

console.log(`Sync report against: ${incomingPath}`);
console.log(`  Total incoming lines: ${incoming.length}`);
console.log(`  Reused translations:  ${reused}`);
console.log(`  Changed English text: ${changedEn.length}`);
console.log(`  New strings added:    ${added.length}`);

if (changedEn.length > 0) {
  console.log('\nChanged English strings:');
  for (const c of changedEn) {
    console.log(`  L${c.line} ${c.key}: "${c.oldEn}" -> "${c.newEn}"`);
  }
}
if (added.length > 0) {
  console.log('\nNew strings:');
  for (const a of added) {
    console.log(`  L${a.line} ${a.key}: "${a.en}"`);
  }
}

if (writeMode) {
  const out = '\uFEFF' + mergedLines.join('\r\n') + '\r\n';
  fs.writeFileSync(currentPath, out, 'utf8');
  console.log(`\n[OK] Wrote merged output to ${path.relative(rootDir, currentPath)}`);
} else {
  console.log('\nDry run complete. Pass --write to update languages/ru.txt.');
}
