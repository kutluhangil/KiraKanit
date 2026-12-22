#!/usr/bin/env node
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const vectorsPath = path.join(rootDir, 'shared/fixtures/integrity/vectors.json');

export function sha256Hex(buffer) {
  return crypto.createHash('sha256').update(buffer).digest('hex');
}

export function buildCanonicalManifest(reportId, entries) {
  const sorted = [...entries].sort((a, b) => {
    if (a.roomSort !== b.roomSort) return a.roomSort - b.roomSort;
    if (a.roomId !== b.roomId) return a.roomId < b.roomId ? -1 : 1;
    if (a.stepKey !== b.stepKey) return a.stepKey < b.stepKey ? -1 : 1;
    if (a.mediaId !== b.mediaId) return a.mediaId < b.mediaId ? -1 : 1;
    return 0;
  });
  const lines = ['v1', reportId];
  for (const e of sorted) {
    lines.push(`${e.roomSort}|${e.roomId}|${e.stepKey}|${e.mediaId}|${e.sha256.toLowerCase()}|${e.capturedAtIsoUtc}`);
  }
  return lines.join('\n');
}

export function computeManifestSha256(reportId, entries) {
  return sha256Hex(Buffer.from(buildCanonicalManifest(reportId, entries), 'utf8'));
}

export function evaluateClockDrift(deviceEpochSeconds, serverEpochSeconds, toleranceSeconds = 300) {
  const absDriftSeconds = Math.abs(serverEpochSeconds - deviceEpochSeconds);
  return {
    absDriftSeconds,
    warning: absDriftSeconds > toleranceSeconds,
  };
}

export function extractIpPrefix(ip) {
  const trimmed = String(ip || '').trim();
  if (/^\d{1,3}(\.\d{1,3}){3}$/.test(trimmed)) {
    const parts = trimmed.split('.');
    if (parts.every((p) => Number(p) >= 0 && Number(p) <= 255)) {
      return `${parts[0]}.${parts[1]}`;
    }
  }
  if (trimmed.includes(':')) {
    const parts = trimmed.split(':').filter((p) => p.length > 0);
    if (parts.length >= 2 && parts.every((p) => /^[0-9a-fA-F]{1,4}$/.test(p))) {
      return `${parts[0].toLowerCase()}:${parts[1].toLowerCase()}`;
    }
  }
  return 'unknown';
}

export function buildPdfFilename(city, dateIso, kind, version) {
  const map = {
    ç: 'c', Ç: 'C', ğ: 'g', Ğ: 'G', ı: 'i', İ: 'I',
    ö: 'o', Ö: 'O', ş: 's', Ş: 'S', ü: 'u', Ü: 'U',
    â: 'a', Â: 'A', î: 'i', Î: 'I', û: 'u', Û: 'U',
  };
  const asciiCity = String(city || 'Mulk')
    .replace(/[çÇğĞıİöÖşŞüÜâÂîÎûÛ]/g, (ch) => map[ch] || ch)
    .replace(/[^A-Za-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'Mulk';
  const kindLabel = kind === 'move_out' ? 'cikis' : 'giris';
  return `KiraKanit_${asciiCity}_${dateIso}_${kindLabel}_v${version}.pdf`;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const vectors = JSON.parse(fs.readFileSync(vectorsPath, 'utf8'));
  const shouldFix = process.argv.includes('--update');
  let failures = 0;

  for (const v of vectors.mediaHashVectors) {
    const actual = sha256Hex(Buffer.from(v.payloadBase64, 'base64'));
    if (shouldFix) {
      v.expectedSha256 = actual;
    } else if (actual !== v.expectedSha256) {
      console.error(`FAIL mediaHash[${v.id}]: got ${actual}, expected ${v.expectedSha256}`);
      failures++;
    }
  }

  for (const v of vectors.manifestVectors) {
    const canonical = buildCanonicalManifest(v.reportId, v.entries);
    const actual = sha256Hex(Buffer.from(canonical, 'utf8'));
    if (shouldFix) {
      v.expectedCanonical = canonical;
      v.expectedManifestSha256 = actual;
    } else {
      if (canonical !== v.expectedCanonical) {
        console.error(`FAIL manifest canonical[${v.id}]`);
        failures++;
      }
      if (actual !== v.expectedManifestSha256) {
        console.error(`FAIL manifest sha256[${v.id}]: got ${actual}, expected ${v.expectedManifestSha256}`);
        failures++;
      }
    }
  }

  for (const v of vectors.clockDriftVectors) {
    const res = evaluateClockDrift(v.deviceEpochSeconds, v.serverEpochSeconds, v.toleranceSeconds);
    if (res.warning !== v.expectedWarning || res.absDriftSeconds !== v.expectedAbsDriftSeconds) {
      console.error(`FAIL clockDrift[${v.id}]:`, res);
      failures++;
    }
  }

  for (const v of vectors.ipPrefixVectors) {
    const actual = extractIpPrefix(v.input);
    if (actual !== v.expected) {
      console.error(`FAIL ipPrefix[${v.input}]: got ${actual}, expected ${v.expected}`);
      failures++;
    }
  }

  for (const v of vectors.turkishCaseVectors) {
    if (v.expectedUpper) {
      const actual = v.input.toLocaleUpperCase('tr-TR');
      if (actual !== v.expectedUpper) {
        console.error(`FAIL trUpper[${v.input}]: got ${actual}, expected ${v.expectedUpper}`);
        failures++;
      }
    }
    if (v.expectedLower) {
      const actual = v.input.toLocaleLowerCase('tr-TR');
      if (actual !== v.expectedLower) {
        console.error(`FAIL trLower[${v.input}]: got ${actual}, expected ${v.expectedLower}`);
        failures++;
      }
    }
  }

  for (const v of vectors.pdfFilenameVectors) {
    const actual = buildPdfFilename(v.city, v.dateIso, v.kind, v.version);
    if (actual !== v.expected) {
      console.error(`FAIL pdfFilename[${v.city}]: got ${actual}, expected ${v.expected}`);
      failures++;
    }
  }

  if (shouldFix) {
    fs.writeFileSync(vectorsPath, JSON.stringify(vectors, null, 2) + '\n', 'utf8');
    console.log('Updated vectors.json with computed hashes.');
    process.exit(0);
  }

  if (failures > 0) {
    console.error(`Integrity validation failed with ${failures} error(s).`);
    process.exit(1);
  }
  console.log(
    `OK: ${vectors.mediaHashVectors.length} media, ${vectors.manifestVectors.length} manifest, ` +
    `${vectors.clockDriftVectors.length} clockDrift, ${vectors.ipPrefixVectors.length} ipPrefix, ` +
    `${vectors.turkishCaseVectors.length} turkishCase, ${vectors.pdfFilenameVectors.length} pdfFilename vectors passed.`
  );
}
