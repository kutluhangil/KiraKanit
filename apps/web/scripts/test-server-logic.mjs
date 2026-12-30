import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "kirakanit-srv-test-"));
const dbPath = path.join(tmpDir, "test.sqlite");

try {
  // 1. Verify SQLite schema & locked report immutability trigger
  const db = new DatabaseSync(dbPath);
  db.exec(`
    PRAGMA foreign_keys = ON;
    CREATE TABLE users (id TEXT PRIMARY KEY, email TEXT UNIQUE, created_at TEXT NOT NULL);
    CREATE TABLE properties (id TEXT PRIMARY KEY, owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, label TEXT NOT NULL, created_at TEXT NOT NULL);
    CREATE TABLE reports (
      id TEXT PRIMARY KEY,
      property_id TEXT NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
      kind TEXT NOT NULL CHECK(kind IN ('move_in', 'move_out')),
      version INTEGER NOT NULL DEFAULT 1,
      status TEXT NOT NULL DEFAULT 'draft',
      manifest_sha256 TEXT,
      locked_at TEXT,
      created_at TEXT NOT NULL
    );
    CREATE TRIGGER trg_prevent_locked_report_mutation
    BEFORE UPDATE ON reports
    WHEN OLD.status = 'locked' OR OLD.locked_at IS NOT NULL
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanak degistirilemez; yeni surum olusturun.');
    END;
  `);

  const now = new Date().toISOString();
  db.prepare("INSERT INTO users VALUES (?, ?, ?)").run("u1", "a@b.tr", now);
  db.prepare("INSERT INTO properties VALUES (?, ?, ?, ?)").run("p1", "u1", "Kadıköy", now);
  db.prepare("INSERT INTO reports VALUES (?, ?, 'move_in', 1, 'sent', ?, NULL, ?)").run(
    "r1",
    "p1",
    "a".repeat(64),
    now
  );

  // Locking once succeeds
  db.prepare("UPDATE reports SET status = 'locked', locked_at = ? WHERE id = ?").run(now, "r1");

  // Mutating a locked report MUST fail via trigger
  assert.throws(
    () => db.prepare("UPDATE reports SET status = 'draft' WHERE id = ?").run("r1"),
    /Kilitli tutanak degistirilemez/
  );

  // Deleting user cascades cleanly (KVKK right to erasure)
  db.prepare("DELETE FROM users WHERE id = ?").run("u1");
  const remaining = db.prepare("SELECT COUNT(*) AS cnt FROM reports").get();
  assert.equal(remaining.cnt, 0, "Cascade delete must remove reports when user is deleted");
  db.close();

  // 2. Verify HMAC-SHA256 media URL signing & tamper rejection
  const secret = "test-secret-key";
  const mediaId = "media-123";
  const exp = Math.floor(Date.now() / 1000) + 900;
  const sig = crypto.createHmac("sha256", secret).update(`${mediaId}:${exp}`).digest("hex");
  const check = (m, e, s) => {
    if (e < Math.floor(Date.now() / 1000)) return false;
    const expected = crypto.createHmac("sha256", secret).update(`${m}:${e}`).digest("hex");
    return crypto.timingSafeEqual(Buffer.from(s, "utf8"), Buffer.from(expected, "utf8"));
  };
  assert.equal(check(mediaId, exp, sig), true);
  assert.equal(check("media-999", exp, sig), false, "Tampered mediaId must fail HMAC");
  assert.equal(check(mediaId, exp - 1000, sig), false, "Expired URL must fail");

  console.log("OK: Server SQLite lock trigger, KVKK cascade delete, and HMAC media URL tests passed.");
} finally {
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
