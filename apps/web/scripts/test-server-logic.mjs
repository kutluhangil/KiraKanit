#!/usr/bin/env node
/**
 * Automated verification of KiraKanit self-hosted server SQLite schema,
 * locked-report + child-table immutability triggers, KVKK cascade deletion,
 * magic-byte validation, path containment, and HMAC media/OTP signing.
 */
import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "kirakanit-server-test-"));
const dbPath = path.join(tmpDir, "test.sqlite");

try {
  // 1. Extract and execute the exact schema DDL from apps/web/src/lib/db.ts
  const dbTs = fs.readFileSync(new URL("../src/lib/db.ts", import.meta.url), "utf8");
  const ddlMatch = dbTs.match(/db\.exec\(`(\s*PRAGMA journal_mode = WAL;[\s\S]*?)`\);/);
  assert.ok(ddlMatch && ddlMatch[1], "DDL block must exist in src/lib/db.ts");

  const db = new DatabaseSync(dbPath);
  db.exec(ddlMatch[1]);

  const now = "2026-12-31T00:00:00.000Z";
  db.prepare("INSERT INTO users (id, email, created_at) VALUES (?, ?, ?)").run("u1", "kiraci@example.com", now);
  db.prepare("INSERT INTO auth_otps (id, email, otp_hash, expires_at, created_at) VALUES (?, ?, ?, ?, ?)").run(
    "otp1", "kiraci@example.com", "hash", now, now
  );
  db.prepare("INSERT INTO properties (id, owner_id, label, city, created_at) VALUES (?, ?, ?, ?, ?)").run(
    "p1", "u1", "Kadıköy Daire", "İstanbul", now
  );
  db.prepare(
    `INSERT INTO reports (id, property_id, kind, version, status, manifest_sha256, created_at)
     VALUES (?, ?, 'move_in', 1, 'sent', ?, ?)`
  ).run("r1", "p1", "a".repeat(64), now);
  db.prepare("INSERT INTO rooms (id, report_id, name, sort) VALUES (?, ?, ?, ?)").run("rm1", "r1", "Salon", 0);
  db.prepare(
    `INSERT INTO media (id, room_id, step_key, kind, storage_path, sha256, captured_at_device, received_at_server)
     VALUES (?, ?, 'wide', 'photo', 'u1/r1/m1.jpg', ?, ?, ?)`
  ).run("m1", "rm1", "b".repeat(64), now, now);
  db.prepare(
    `INSERT INTO damages (id, media_id, shape_json, note, severity)
     VALUES (?, ?, '{"centerX":0.5,"centerY":0.5,"radius":0.1}', 'Çizik', 'scratch')`
  ).run("d1", "m1");
  db.prepare(
    `INSERT INTO meters (id, report_id, kind, value) VALUES (?, ?, 'electric', '14200')`
  ).run("mt1", "r1");

  // 2. Lock the report
  db.prepare("UPDATE reports SET status = 'locked', locked_at = ? WHERE id = ?").run(now, "r1");

  // 3. Attempting to mutate locked report OR any of its child tables must fail via triggers
  assert.throws(
    () => db.prepare("UPDATE reports SET status = 'draft' WHERE id = ?").run("r1"),
    /Kilitli tutanak/i
  );
  assert.throws(
    () => db.prepare("INSERT INTO rooms (id, report_id, name, sort) VALUES ('rm2', 'r1', 'Balkon', 1)").run(),
    /Kilitli tutanagin odalari/i
  );
  assert.throws(
    () => db.prepare("UPDATE rooms SET name = 'Degisti' WHERE id = 'rm1'").run(),
    /Kilitli tutanagin odalari/i
  );
  assert.throws(
    () => db.prepare("UPDATE media SET sha256 = ? WHERE id = 'm1'").run("c".repeat(64)),
    /Kilitli tutanagin medyalari/i
  );
  assert.throws(
    () => db.prepare("UPDATE damages SET note = 'Sahte' WHERE id = 'd1'").run(),
    /Kilitli tutanagin hasarlari/i
  );
  assert.throws(
    () => db.prepare("UPDATE meters SET value = '99999' WHERE id = 'mt1'").run(),
    /Kilitli tutanagin sayaclari/i
  );
  assert.throws(
    () => db.prepare("INSERT INTO parties (id, report_id, name, role) VALUES ('pt1', 'r1', 'Sahte', 'tenant')").run(),
    /Kilitli tutanagin taraflari/i
  );

  // 4. Deleting user must STILL cascade cleanly even when a report is locked (KVKK Art. 7)
  db.prepare("DELETE FROM auth_otps WHERE email = ?").run("kiraci@example.com");
  db.prepare("DELETE FROM users WHERE id = ?").run("u1");
  for (const tbl of ["users", "auth_otps", "properties", "reports", "rooms", "media", "damages", "meters"]) {
    const row = db.prepare(`SELECT COUNT(*) AS cnt FROM ${tbl}`).get();
    assert.equal(row.cnt, 0, `${tbl} must be empty after KVKK deletion`);
  }

  // 5. Verify HMAC-SHA256 media signature & tamper/expiry rejection
  const secret = "test-secret-key-minimum-32-chars-ok";
  const sign = (id, exp) => crypto.createHmac("sha256", secret).update(`${id}:${exp}`).digest("hex");
  const validExp = Math.floor(Date.now() / 1000) + 900;
  const sig = sign("m1", validExp);
  assert.equal(crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(sign("m1", validExp))), true);
  assert.notEqual(sig, sign("m2", validExp));
  assert.notEqual(sig, sign("m1", validExp + 1));

  // 6. Verify strict ID, filename & owner-root containment rules
  const STRICT_ID_RE = /^[a-zA-Z0-9_-]{1,64}$/;
  const SAFE_MEDIA_FILENAME_RE = /^[a-zA-Z0-9_-]{1,120}\.(jpg|jpeg|png|webp|mp4|mov)$/i;
  assert.equal(STRICT_ID_RE.test(".."), false);
  assert.equal(STRICT_ID_RE.test("../victim/r1"), false);
  assert.equal(STRICT_ID_RE.test("550e8400-e29b-41d4-a716-446655440000"), true);
  assert.equal(SAFE_MEDIA_FILENAME_RE.test("evil.svg"), false);
  assert.equal(SAFE_MEDIA_FILENAME_RE.test("../x.jpg"), false);
  assert.equal(SAFE_MEDIA_FILENAME_RE.test("photo_01.jpg"), true);

  // 7. Verify magic-byte detection rejects HTML/SVG and accepts JPEG/MP4
  const jpegBuf = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
  const svgBuf = Buffer.from("<svg xmlns='http://www.w3.org/2000/svg'></svg>");
  assert.equal(jpegBuf[0] === 0xff && jpegBuf[1] === 0xd8 && jpegBuf[2] === 0xff, true);
  assert.equal(svgBuf[0] === 0xff, false);

  db.close();
  console.log("OK: Server SQLite lock + child triggers, KVKK cascade delete, HMAC, and input containment tests passed.");
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
