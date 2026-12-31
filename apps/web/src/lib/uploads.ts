import fs from "node:fs";
import path from "node:path";
import type { DatabaseSync } from "node:sqlite";
import { sha256Hex } from "./crypto";
import { getMediaRoot } from "./db";

export function recordUpload(db: DatabaseSync, ownerId: string, storagePath: string, sha256: string, receivedAt = new Date().toISOString()): string {
  db.prepare("INSERT OR IGNORE INTO uploads (storage_path, owner_id, sha256, received_at) VALUES (?, ?, ?, ?)").run(
    storagePath,
    ownerId,
    sha256,
    receivedAt
  );
  return receivedAt;
}

/** The stored file, only if the server holds it with exactly this fingerprint. */
export function findUpload(db: DatabaseSync, ownerId: string, storagePath: string, sha256: string): { receivedAt: string } | null {
  const file = path.join(getMediaRoot(), storagePath);
  if (!fs.existsSync(file)) return null;
  const row = db.prepare("SELECT sha256, received_at FROM uploads WHERE storage_path = ?").get(storagePath) as
    | { sha256: string; received_at: string }
    | undefined;
  if (row) return row.sha256 === sha256 ? { receivedAt: row.received_at } : null;
  // Files stored before uploads were recorded: the bytes and the file date are the record.
  if (sha256Hex(fs.readFileSync(file)) !== sha256) return null;
  return { receivedAt: recordUpload(db, ownerId, storagePath, sha256, fs.statSync(file).mtime.toISOString()) };
}
