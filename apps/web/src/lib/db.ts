import fs from "node:fs";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";

let cachedDb: DatabaseSync | null = null;
let lastCleanupAt = 0;

export function getMediaRoot(): string {
  const dir = process.env.KIRAKANIT_MEDIA_DIR ?? "/tmp/kirakanit-media";
  fs.mkdirSync(dir, { recursive: true });
  return dir;
}

function ensureColumn(db: DatabaseSync, table: string, column: string, definition: string) {
  const cols = db.prepare(`PRAGMA table_info(${table})`).all() as Array<{ name: string }>;
  if (!cols.some((c) => c.name === column)) {
    db.exec(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`);
  }
}

export function cleanupExpiredAuthRecords(db: DatabaseSync) {
  const now = Date.now();
  if (now - lastCleanupAt < 60 * 60 * 1000) return;
  lastCleanupAt = now;
  const nowIso = new Date(now).toISOString();
  const otpCutoff = new Date(now - 24 * 60 * 60 * 1000).toISOString();
  const inviteCutoff = new Date(now - 30 * 24 * 60 * 60 * 1000).toISOString();
  try {
    db.prepare("DELETE FROM sessions WHERE expires_at < ?").run(nowIso);
    db.prepare("DELETE FROM auth_otps WHERE created_at < ?").run(otpCutoff);
    db.prepare("DELETE FROM report_invites WHERE used_at IS NULL AND expires_at < ?").run(inviteCutoff);
  } catch {
    // Non-fatal periodic cleanup
  }
}

export function getDb(): DatabaseSync {
  if (cachedDb) return cachedDb;

  const dbPath = process.env.KIRAKANIT_DB_PATH ?? "/tmp/kirakanit.sqlite";
  fs.mkdirSync(path.dirname(dbPath), { recursive: true });

  const db = new DatabaseSync(dbPath);
  db.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA synchronous = FULL;
    PRAGMA wal_autocheckpoint = 1000;
    PRAGMA foreign_keys = ON;
    PRAGMA busy_timeout = 5000;

    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT UNIQUE,
      apple_sub TEXT UNIQUE,
      apple_refresh_token TEXT,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS auth_otps (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL,
      otp_hash TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      used_at TEXT,
      failed_attempts INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY,
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      expires_at TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS properties (
      id TEXT PRIMARY KEY,
      owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      label TEXT NOT NULL,
      address_text TEXT,
      city TEXT,
      floor_unit TEXT,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS reports (
      id TEXT PRIMARY KEY,
      property_id TEXT NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
      kind TEXT NOT NULL CHECK(kind IN ('move_in', 'move_out')),
      based_on TEXT,
      version INTEGER NOT NULL DEFAULT 1 CHECK(version >= 1),
      status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft', 'sent', 'approved', 'disputed', 'locked')),
      manifest_sha256 TEXT,
      locked_at TEXT,
      key_count INTEGER NOT NULL DEFAULT 0,
      fixtures_json TEXT NOT NULL DEFAULT '[]',
      tr_details_json TEXT NOT NULL DEFAULT '{}',
      created_at TEXT NOT NULL
    );

    CREATE TRIGGER IF NOT EXISTS trg_prevent_locked_report_mutation
    BEFORE UPDATE ON reports
    WHEN OLD.status = 'locked' OR OLD.locked_at IS NOT NULL
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanak degistirilemez; yeni surum olusturun.');
    END;

    CREATE TABLE IF NOT EXISTS parties (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      role TEXT NOT NULL CHECK(role IN ('tenant', 'landlord', 'agent')),
      contact_hint TEXT
    );

    CREATE TABLE IF NOT EXISTS rooms (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      sort INTEGER NOT NULL DEFAULT 0
    );

    CREATE TABLE IF NOT EXISTS media (
      id TEXT PRIMARY KEY,
      room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
      step_key TEXT NOT NULL,
      kind TEXT NOT NULL CHECK(kind IN ('photo', 'video')),
      storage_path TEXT NOT NULL,
      sha256 TEXT NOT NULL,
      captured_at_device TEXT NOT NULL,
      received_at_server TEXT NOT NULL,
      width INTEGER,
      height INTEGER
    );

    -- What the server itself received, and when. Clients cannot set either.
    CREATE TABLE IF NOT EXISTS uploads (
      storage_path TEXT PRIMARY KEY,
      owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      sha256 TEXT NOT NULL,
      received_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS damages (
      id TEXT PRIMARY KEY,
      media_id TEXT NOT NULL REFERENCES media(id) ON DELETE CASCADE,
      shape_json TEXT NOT NULL,
      note TEXT,
      severity TEXT NOT NULL CHECK(severity IN ('scratch', 'broken', 'stain', 'missing', 'not_working')),
      existed_at_move_in INTEGER NOT NULL DEFAULT 0
    );

    CREATE TABLE IF NOT EXISTS meters (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
      kind TEXT NOT NULL CHECK(kind IN ('electric', 'water', 'gas')),
      value TEXT,
      subscriber_no TEXT,
      media_id TEXT
    );

    CREATE TABLE IF NOT EXISTS approvals (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
      party_id TEXT,
      decision TEXT NOT NULL CHECK(decision IN ('approved', 'disputed')),
      note TEXT,
      verified_email TEXT NOT NULL,
      ip_prefix TEXT NOT NULL,
      manifest_sha256 TEXT NOT NULL,
      decided_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS report_invites (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
      party_id TEXT,
      token_hash TEXT NOT NULL UNIQUE,
      otp_hash TEXT,
      otp_expires_at TEXT,
      otp_attempts INTEGER NOT NULL DEFAULT 0,
      recipient_email TEXT,
      expires_at TEXT NOT NULL,
      used_at TEXT,
      created_at TEXT NOT NULL
    );

    -- Child-table immutability triggers: prevent INSERT or UPDATE on locked reports
    CREATE TRIGGER IF NOT EXISTS trg_lock_parties_ins
    BEFORE INSERT ON parties
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin taraflari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_parties_upd
    BEFORE UPDATE ON parties
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = OLD.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
      OR EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin taraflari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_rooms_ins
    BEFORE INSERT ON rooms
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin odalari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_rooms_upd
    BEFORE UPDATE ON rooms
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = OLD.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
      OR EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin odalari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_media_ins
    BEFORE INSERT ON media
    WHEN EXISTS (
      SELECT 1 FROM rooms rm JOIN reports rep ON rep.id = rm.report_id
      WHERE rm.id = NEW.room_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    )
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin medyalari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_media_upd
    BEFORE UPDATE ON media
    WHEN EXISTS (
      SELECT 1 FROM rooms rm JOIN reports rep ON rep.id = rm.report_id
      WHERE rm.id = OLD.room_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    ) OR EXISTS (
      SELECT 1 FROM rooms rm JOIN reports rep ON rep.id = rm.report_id
      WHERE rm.id = NEW.room_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    )
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin medyalari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_damages_ins
    BEFORE INSERT ON damages
    WHEN EXISTS (
      SELECT 1 FROM media m JOIN rooms rm ON rm.id = m.room_id JOIN reports rep ON rep.id = rm.report_id
      WHERE m.id = NEW.media_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    )
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin hasarlari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_damages_upd
    BEFORE UPDATE ON damages
    WHEN EXISTS (
      SELECT 1 FROM media m JOIN rooms rm ON rm.id = m.room_id JOIN reports rep ON rep.id = rm.report_id
      WHERE m.id = OLD.media_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    ) OR EXISTS (
      SELECT 1 FROM media m JOIN rooms rm ON rm.id = m.room_id JOIN reports rep ON rep.id = rm.report_id
      WHERE m.id = NEW.media_id AND (rep.status = 'locked' OR rep.locked_at IS NOT NULL)
    )
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin hasarlari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_meters_ins
    BEFORE INSERT ON meters
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin sayaclari degistirilemez.');
    END;

    CREATE TRIGGER IF NOT EXISTS trg_lock_meters_upd
    BEFORE UPDATE ON meters
    WHEN EXISTS (SELECT 1 FROM reports WHERE id = OLD.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
      OR EXISTS (SELECT 1 FROM reports WHERE id = NEW.report_id AND (status = 'locked' OR locked_at IS NOT NULL))
    BEGIN
      SELECT RAISE(ABORT, 'Kilitli tutanagin sayaclari degistirilemez.');
    END;

    CREATE INDEX IF NOT EXISTS idx_properties_owner ON properties(owner_id);
    CREATE INDEX IF NOT EXISTS idx_reports_property ON reports(property_id);
    CREATE INDEX IF NOT EXISTS idx_reports_manifest ON reports(manifest_sha256);
    CREATE INDEX IF NOT EXISTS idx_rooms_report ON rooms(report_id);
    CREATE INDEX IF NOT EXISTS idx_media_room ON media(room_id);
    CREATE INDEX IF NOT EXISTS idx_damages_media ON damages(media_id);
    CREATE INDEX IF NOT EXISTS idx_meters_report ON meters(report_id);
    CREATE INDEX IF NOT EXISTS idx_parties_report ON parties(report_id);
    CREATE INDEX IF NOT EXISTS idx_approvals_report ON approvals(report_id);
    CREATE INDEX IF NOT EXISTS idx_invites_report ON report_invites(report_id);
    CREATE INDEX IF NOT EXISTS idx_auth_otps_email_created ON auth_otps(email, created_at DESC);
    CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(user_id);
    CREATE INDEX IF NOT EXISTS idx_sessions_expires ON sessions(expires_at);
  `);

  // Safe additive migrations for existing SQLite databases on macmini-server
  ensureColumn(db, "users", "apple_refresh_token", "TEXT");
  ensureColumn(db, "auth_otps", "failed_attempts", "INTEGER NOT NULL DEFAULT 0");
  ensureColumn(db, "reports", "tr_details_json", "TEXT NOT NULL DEFAULT '{}'");
  ensureColumn(db, "meters", "subscriber_no", "TEXT");
  ensureColumn(db, "report_invites", "otp_attempts", "INTEGER NOT NULL DEFAULT 0");
  ensureColumn(db, "reports", "content_sha256", "TEXT");
  ensureColumn(db, "report_invites", "content_sha256", "TEXT");
  ensureColumn(db, "report_invites", "sender_email", "TEXT");
  ensureColumn(db, "report_invites", "sender_ip_prefix", "TEXT");

  cachedDb = db;
  return db;
}
