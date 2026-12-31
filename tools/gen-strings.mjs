#!/usr/bin/env node
/**
 * Reads shared/strings/{tr,en}.json and generates:
 *  - apps/ios/App/Resources/Localizable.xcstrings, InfoPlist.xcstrings
 *  - apps/ios/DesignSystem/L.swift (typed access)
 *  - apps/android/app/src/main/res/values/strings.xml (tr default)
 *  - apps/android/app/src/main/res/values-en/strings.xml
 *
 * Placeholders are written {0}, {1} and become %1$@ on iOS and %1$s on Android.
 * Keys that start with "infoplist_" only go to InfoPlist.xcstrings.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');

const tr = JSON.parse(fs.readFileSync(path.join(rootDir, 'shared/strings/tr.json'), 'utf8'));
const en = JSON.parse(fs.readFileSync(path.join(rootDir, 'shared/strings/en.json'), 'utf8'));

const missing = [
  ...Object.keys(tr).filter((k) => !(k in en)).map((k) => `en: ${k}`),
  ...Object.keys(en).filter((k) => !(k in tr)).map((k) => `tr: ${k}`),
];
const placeholders = (text) => [...new Set(text.match(/\{\d\}/g) ?? [])].sort();
for (const k of Object.keys(tr)) {
  if (k in en && placeholders(tr[k]).join() !== placeholders(en[k]).join()) missing.push(`placeholder: ${k}`);
}
if (missing.length) {
  console.error(`Missing or mismatched strings:\n${missing.join('\n')}`);
  process.exit(1);
}

const isInfoPlist = (key) => key.startsWith('infoplist_');
const withPlaceholders = (text, suffix) =>
  /\{\d\}/.test(text)
    ? text.replace(/%/g, '%%').replace(/\{(\d)\}/g, (_, n) => `%${Number(n) + 1}$${suffix}`)
    : text;

function catalog(keys, rename = (k) => k) {
  const strings = {};
  for (const key of keys) {
    strings[rename(key)] = {
      extractionState: 'manual',
      localizations: Object.fromEntries(
        Object.entries({ tr, en }).map(([lang, dict]) => [
          lang,
          { stringUnit: { state: 'translated', value: withPlaceholders(dict[key], '@') } },
        ])
      ),
    };
  }
  return JSON.stringify({ sourceLanguage: 'tr', strings, version: '1.0' }, null, 2) + '\n';
}

const appKeys = Object.keys(tr).filter((k) => !isInfoPlist(k));
const xcstringsOut = path.join(rootDir, 'apps/ios/App/Resources/Localizable.xcstrings');
fs.mkdirSync(path.dirname(xcstringsOut), { recursive: true });
fs.writeFileSync(xcstringsOut, catalog(appKeys), 'utf8');
fs.writeFileSync(
  path.join(rootDir, 'apps/ios/App/Resources/InfoPlist.xcstrings'),
  catalog(Object.keys(tr).filter(isInfoPlist), (k) => k.replace('infoplist_', '')),
  'utf8'
);

const camel = (key) => key.replace(/_([a-z0-9])/g, (_, c) => c.toUpperCase());
const accessors = appKeys.map((key) => {
  const count = placeholders(tr[key]).length;
  if (!count) return `    public static var ${camel(key)}: String { String(localized: "${key}") }`;
  const names = Array.from({ length: count }, (_, i) => `a${i}`);
  const params = names.map((n) => `_ ${n}: CustomStringConvertible`).join(', ');
  const args = names.map((n) => `${n}.description`).join(', ');
  return `    public static func ${camel(key)}(${params}) -> String {\n        String(format: String(localized: "${key}"), ${args})\n    }`;
});
const swiftOut = path.join(rootDir, 'apps/ios/DesignSystem/L.swift');
fs.writeFileSync(
  swiftOut,
  `// GENERATED FILE — DO NOT EDIT.\n// Source: shared/strings/*.json\n// Regenerate: node tools/gen-strings.mjs\n\nimport Foundation\n\npublic enum L {\n${accessors.join('\n')}\n}\n`,
  'utf8'
);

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
    ...appKeys.map((k) => {
      const formatted = /\{\d\}/.test(dict[k]) ? '' : ' formatted="false"';
      return `    <string name="${k}"${formatted}>${escapeXml(withPlaceholders(dict[k], 's'))}</string>`;
    }),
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

// The approval page names stored values (rooms, steps, damage) exactly as the apps do.
const webKeys = Object.keys(tr).filter((k) => /^(room_|step_|severity_|meter_(electric|water|gas)$|role_|paint_|home_duplex|currency_|pay_|system_|report_kind_|status_|legal_boundary)/.test(k) && !k.endsWith('_hint') && !/^room_(not|summary|detail)/.test(k));
const pick = (dict) => Object.fromEntries(webKeys.map((k) => [k, dict[k]]));
const webOut = path.join(rootDir, 'apps/web/src/lib/strings.ts');
fs.writeFileSync(
  webOut,
  `// GENERATED FILE, DO NOT EDIT. Source: shared/strings. Regenerate: node tools/gen-strings.mjs\nexport const STRINGS = ${JSON.stringify({ tr: pick(tr), en: pick(en) }, null, 2)} as const;\n`,
  'utf8'
);
console.log(`Generated ${webOut}`);
console.log(`Generated ${xcstringsOut}`);
console.log(`Generated ${outTr}, ${outEn}`);
