#!/usr/bin/env node
/**
 * Reads shared/strings/{tr,en}.json and generates:
 *  - apps/ios/App/Resources/Localizable.xcstrings
 *  - apps/android/app/src/main/res/values/strings.xml (tr default)
 *  - apps/android/app/src/main/res/values-en/strings.xml
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');

const tr = JSON.parse(fs.readFileSync(path.join(rootDir, 'shared/strings/tr.json'), 'utf8'));
const en = JSON.parse(fs.readFileSync(path.join(rootDir, 'shared/strings/en.json'), 'utf8'));

const stringsCatalog = {
  sourceLanguage: 'tr',
  strings: {},
  version: '1.0',
};

for (const key of Object.keys(tr)) {
  stringsCatalog.strings[key] = {
    extractionState: 'manual',
    localizations: {
      tr: { stringUnit: { state: 'translated', value: tr[key] } },
      en: { stringUnit: { state: 'translated', value: en[key] ?? tr[key] } },
    },
  };
}

const xcstringsOut = path.join(rootDir, 'apps/ios/App/Resources/Localizable.xcstrings');
fs.mkdirSync(path.dirname(xcstringsOut), { recursive: true });
fs.writeFileSync(xcstringsOut, JSON.stringify(stringsCatalog, null, 2) + '\n', 'utf8');

function escapeXml(str) {
  return str
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '\\"')
    .replace(/'/g, "\\'");
}

function writeAndroidXml(dict, folder) {
  const lines = [
    '<?xml version="1.0" encoding="utf-8"?>',
    '<!-- GENERATED FILE — DO NOT EDIT. Source: shared/strings/*.json -->',
    '<resources>',
    ...Object.entries(dict).map(([k, v]) => `    <string name="${k}">${escapeXml(v)}</string>`),
    '</resources>',
    '',
  ];
  const outPath = path.join(rootDir, 'apps/android/app/src/main/res', folder, 'strings.xml');
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, lines.join('\n'), 'utf8');
  return outPath;
}

const outTr = writeAndroidXml(tr, 'values');
const outEn = writeAndroidXml(en, 'values-en');

console.log(`Generated ${xcstringsOut}`);
console.log(`Generated ${outTr}, ${outEn}`);
