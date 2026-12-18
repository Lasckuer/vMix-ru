#!/usr/bin/env node
/**
 * vMix RU — Strict Localization Validator
 *
 * Checks:
 *  1. UTF-8 with BOM (EF BB BF) and CRLF (\r\n) line endings
 *  2. Strictly 3 tab-separated columns per line (object_name, EnglishText, TranslationText)
 *  3. Zero empty keys, empty English strings, or empty Russian translations
 *  4. Exact preservation of {newline} tokens between English and Russian
 *  5. Exact preservation of URLs (http://, https://, www.)
 *  6. Exact preservation of accelerator '&' markers
 *  7. Consistent trailing ':' punctuation
 *  8. Exact 'vMix' brand casing (no VMIX / Vmix / вмикс)
 *  9. Protection of internal non-translatable WinForms/WPF control defaults
 * 10. Zero known machine-translation artifacts
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const targetPath = process.argv[2]
  ? path.resolve(process.argv[2])
  : path.join(rootDir, 'languages', 'ru.txt');

const errors = [];
const warnings = [];

if (!fs.existsSync(targetPath)) {
  console.error(`[FAIL] File not found: ${targetPath}`);
  process.exit(1);
}

const buf = fs.readFileSync(targetPath);

// 1. Check UTF-8 BOM
if (buf.length < 3 || buf[0] !== 0xef || buf[1] !== 0xbb || buf[2] !== 0xbf) {
  errors.push('File must start with UTF-8 BOM (EF BB BF) for reliable vMix Cyrillic loading.');
}

const raw = buf.slice(3).toString('utf8');

// 2. Check CRLF line endings
if (!raw.includes('\r\n')) {
  errors.push('File must use CRLF (\\r\\n) Windows line endings.');
}
const strayLf = raw.replace(/\r\n/g, '').includes('\n');
if (strayLf) {
  errors.push('Found stray LF (\\n) without CR (\\r). All lines must end with CRLF.');
}

const lines = raw.split('\r\n');
if (lines[lines.length - 1] === '') {
  lines.pop();
} else {
  warnings.push('File does not end with a trailing CRLF.');
}

if (lines.length < 1000) {
  errors.push(`Unexpectedly low line count: ${lines.length} (expected 1254 for vMix 28).`);
}

// Non-translatable internal UI identifiers
const literalControls = new Set([
  'UiMatrixLabel1',
  'UiMatrix1',
  'UiMeterLabel1',
  'VuMeterVertical1',
  '-Inf',
  'https://ndi.video',
]);

// Known bad machine-translation artifacts from official vMix ru.txt
const bannedPhrases = [
  /автобусн/i,
  /тавровая сталь/i,
  /возбудител/i,
  /укус ключевых/i,
  /\bвмикс\b/i,
  /\bVMIX\b/,
  /\bVmix\b/,
  /\bблизко\b/i,
  /быстрая игра/i,
  /прибыль 2/i,
  /сидел/i,
  /крышка/i,
  /уважаемый/i,
  /крутой/i,
  /особенности игры/i,
  /кпд аспект/i,
  /должна быть рядом/i,
  /должен быть рядом/i,
];

const urlRegex = /https?:\/\/[^\s)]+|www\.[^\s),]+/gi;

let nlCount = 0;
let ampCount = 0;
let urlCount = 0;

for (let idx = 0; idx < lines.length; idx++) {
  const lineNo = idx + 1;
  const line = lines[idx];
  const parts = line.split('\t');

  if (parts.length !== 3) {
    errors.push(`Line ${lineNo}: expected 3 tab-separated columns, found ${parts.length}.`);
    continue;
  }

  const [key, en, ru] = parts;

  if (!key.trim()) {
    errors.push(`Line ${lineNo}: empty object_name (column 1).`);
  }
  if (!en.trim()) {
    errors.push(`Line ${lineNo} (${key}): empty EnglishText (column 2).`);
  }
  if (!ru.trim()) {
    errors.push(`Line ${lineNo} (${key}): empty TranslationText (column 3).`);
    continue;
  }

  // Exact {newline} count check
  const enNl = (en.match(/\{newline\}/g) || []).length;
  const ruNl = (ru.match(/\{newline\}/g) || []).length;
  nlCount += ruNl;
  if (enNl !== ruNl) {
    errors.push(
      `Line ${lineNo} (${key}): {newline} count mismatch (en=${enNl}, ru=${ruNl}).`
    );
  }

  // Exact URL preservation
  const enUrls = (en.match(urlRegex) || []).map((u) => u.replace(/[.,]+$/, ''));
  for (const u of enUrls) {
    urlCount++;
    if (!ru.includes(u)) {
      errors.push(`Line ${lineNo} (${key}): missing URL "${u}" in translation.`);
    }
  }

  // Accelerator '&' check
  const enAmp = (en.match(/&[A-Za-z]/g) || []).length;
  const ruAmp = (ru.match(/&[A-Za-zА-Яа-яЁё]/g) || []).length;
  ampCount += ruAmp;
  if (enAmp !== ruAmp) {
    errors.push(
      `Line ${lineNo} (${key}): accelerator '&' mismatch (en=${enAmp}, ru=${ruAmp}).`
    );
  }

  // Trailing colon consistency
  const enColon = en.trimEnd().endsWith(':');
  const ruColon = ru.trimEnd().endsWith(':');
  if (enColon !== ruColon) {
    warnings.push(
      `Line ${lineNo} (${key}): trailing ':' mismatch (en="${en}", ru="${ru}").`
    );
  }

  // Non-translatable control defaults
  if (literalControls.has(en) && ru !== en) {
    errors.push(
      `Line ${lineNo} (${key}): internal control default "${en}" must remain unchanged (got "${ru}").`
    );
  }

  // Banned artifacts & brand casing
  for (const rx of bannedPhrases) {
    if (rx.test(ru)) {
      errors.push(
        `Line ${lineNo} (${key}): banned phrase / brand typo matched ${rx} in "${ru}".`
      );
    }
  }
}

console.log(`vMix RU Validator — ${path.relative(rootDir, targetPath)}`);
console.log(`  Lines:        ${lines.length}`);
console.log(`  {newline}:    ${nlCount} preserved`);
console.log(`  URLs:         ${urlCount} preserved`);
console.log(`  Accelerators: ${ampCount} preserved`);
console.log(`  Warnings:     ${warnings.length}`);
console.log(`  Errors:       ${errors.length}`);

// Also validate install.ps1 is strictly 7-bit ASCII without BOM (required for PS 5.1 `irm | iex`)
const ps1Path = path.join(rootDir, 'install.ps1');
if (fs.existsSync(ps1Path)) {
  const ps1Buf = fs.readFileSync(ps1Path);
  if (ps1Buf.length >= 3 && ps1Buf[0] === 0xef && ps1Buf[1] === 0xbb && ps1Buf[2] === 0xbf) {
    errors.push('install.ps1 must NOT contain a UTF-8 BOM (breaks Windows PowerShell 5.1 `irm | iex`).');
  }
  for (let i = 0; i < ps1Buf.length; i++) {
    if (ps1Buf[i] > 0x7f) {
      errors.push(`install.ps1 contains non-ASCII byte 0x${ps1Buf[i].toString(16)} at offset ${i} (breaks PS 5.1 \`irm | iex\`).`);
      break;
    }
  }
}

if (warnings.length > 0) {
  console.log('\nWarnings:');
  for (const w of warnings) console.log(`  [WARN] ${w}`);
}

if (errors.length > 0) {
  console.error('\nErrors:');
  for (const e of errors) console.error(`  [FAIL] ${e}`);
  process.exit(1);
}

console.log('\n[PASS] All validation gates passed!');
