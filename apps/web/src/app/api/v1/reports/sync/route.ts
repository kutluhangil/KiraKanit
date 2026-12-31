import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, isValidId, isValidMediaFilename, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { findUpload } from "@/lib/uploads";
import { fail } from "@/lib/errors";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const MAX_SYNC_BODY_BYTES = 2 * 1024 * 1024; // 2 MB
const MAX_ROOMS = 50;
const MAX_MEDIA_TOTAL = 500;
const MAX_TEXT_LEN = 2000;
const VALID_ROLES = new Set(["tenant", "landlord", "agent"]);
const VALID_SEVERITIES = new Set(["scratch", "broken", "stain", "missing", "not_working"]);
const VALID_METERS = new Set(["electric", "water", "gas"]);

interface SyncPayload {
  property: {
    id: string;
    label: string;
    address_text?: string;
    city?: string;
    floor_unit?: string;
  };
  report: {
    id: string;
    kind: "move_in" | "move_out";
    based_on?: string | null;
    version: number;
    status: "draft" | "sent" | "approved" | "disputed" | "locked";
    manifest_sha256: string;
    key_count?: number;
    fixtures?: string[];
    tr_details?: Record<string, unknown>;
  };
  parties?: Array<{ id: string; name: string; role: string; contact_hint?: string }>;
  rooms?: Array<{
    id: string;
    name: string;
    sort: number;
    media?: Array<{
      id: string;
      step_key: string;
      kind: string;
      local_filename: string;
      sha256: string;
      captured_at_device: string;
      received_at_server?: string | null;
      width?: number;
      height?: number;
    }>;
    damages?: Array<{
      id: string;
      media_id: string;
      shape: { centerX: number; centerY: number; radius: number };
      note?: string;
      severity: string;
      existed_at_move_in?: boolean;
    }>;
  }>;
  meters?: Array<{ id: string; kind: string; value?: string; subscriber_no?: string; media_id?: string | null }>;
}

function clampStr(v: unknown, max = MAX_TEXT_LEN): string {
  return String(v ?? "").slice(0, max);
}

function clampUnit(v: unknown, fallback: number): number {
  const n = Number(v);
  if (!Number.isFinite(n)) return fallback;
  return Math.max(0, Math.min(1, n));
}

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `reports-sync:${clientIpKey(req)}`, 40, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return fail(req, "Yetkisiz istek.", 401);
  }

  try {
    const rawText = await req.text();
    if (Buffer.byteLength(rawText, "utf8") > MAX_SYNC_BODY_BYTES) {
      return fail(req, "Tutanak verisi çok büyük (en fazla 2 MB).", 413);
    }
    const body = JSON.parse(rawText) as SyncPayload;
    const manifestSha = (body?.report?.manifest_sha256 ?? "").trim().toLowerCase();

    if (
      !isValidId(body?.property?.id) ||
      !isValidId(body?.report?.id) ||
      !["move_in", "move_out"].includes(body?.report?.kind) ||
      !/^[0-9a-f]{64}$/.test(manifestSha)
    ) {
      return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
    }
    if (body.report.based_on && !isValidId(body.report.based_on)) {
      return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
    }

    const rooms = Array.isArray(body.rooms) ? body.rooms : [];
    const parties = Array.isArray(body.parties) ? body.parties : [];
    const meters = Array.isArray(body.meters) ? body.meters : [];
    if (rooms.length > MAX_ROOMS || parties.length > 20 || meters.length > 20) {
      return fail(req, "Oda, taraf veya sayaç sayısı sınırını aşıyor.", 400);
    }

    let totalMedia = 0;
    const reportMediaIds = new Set<string>();
    for (const p of parties) {
      if (!isValidId(p.id) || !VALID_ROLES.has(p.role)) {
        return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
      }
    }
    for (const rm of rooms) {
      if (!isValidId(rm.id)) {
        return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
      }
      for (const m of rm.media ?? []) {
        totalMedia += 1;
        if (
          totalMedia > MAX_MEDIA_TOTAL ||
          !isValidId(m.id) ||
          !isValidMediaFilename(m.local_filename) ||
          !/^[0-9a-f]{64}$/i.test(m.sha256 ?? "")
        ) {
          return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
        }
        reportMediaIds.add(m.id);
      }
      for (const d of rm.damages ?? []) {
        if (!isValidId(d.id) || !VALID_SEVERITIES.has(d.severity)) {
          return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
        }
        if (d.media_id && !isValidId(d.media_id)) {
          return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
        }
      }
    }
    for (const mt of meters) {
      if (!isValidId(mt.id) || !VALID_METERS.has(mt.kind)) {
        return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
      }
    }

    const db = getDb();
    const nowIso = new Date().toISOString();

    // Verify property ownership
    const existingProp = db
      .prepare("SELECT owner_id FROM properties WHERE id = ?")
      .get(body.property.id) as { owner_id: string } | undefined;
    if (existingProp && existingProp.owner_id !== user.userId) {
      return fail(req, "Bu mülk başka bir hesaba ait.", 403);
    }

    // Verify report ownership, property binding, and immutability
    const existingRep = db
      .prepare(
        `SELECT r.status, r.locked_at, r.property_id, p.owner_id
         FROM reports r
         JOIN properties p ON p.id = r.property_id
         WHERE r.id = ?`
      )
      .get(body.report.id) as
      | { status: string; locked_at: string | null; property_id: string; owner_id: string }
      | undefined;

    if (existingRep) {
      if (existingRep.owner_id !== user.userId || existingRep.property_id !== body.property.id) {
        return fail(req, "Bu tutanak başka bir hesaba ait.", 403);
      }
      if (existingRep.status === "locked" || existingRep.locked_at) {
        return fail(req, "Kilitli tutanak değiştirilemez; yeni sürüm oluşturun.", 409);
      }
    }

    // Prevent manifest shadowing of another user's locked report
    const shadowed = db
      .prepare(
        `SELECT r.id, p.owner_id
         FROM reports r
         JOIN properties p ON p.id = r.property_id
         WHERE r.manifest_sha256 = ? AND r.status = 'locked' AND p.owner_id != ?
         LIMIT 1`
      )
      .get(manifestSha, user.userId) as { id: string; owner_id: string } | undefined;
    if (shadowed) {
      return fail(req, "Bu bütünlük özeti başka bir kilitli kayda ait.", 409);
    }

    // Every photo must already be here, with the fingerprint the report claims for it.
    const receivedAt = new Map<string, string>();
    const missing: string[] = [];
    for (const m of rooms.flatMap((rm) => rm.media ?? [])) {
      const upload = findUpload(db, user.userId, path.join(user.userId, body.report.id, m.local_filename), m.sha256.toLowerCase());
      if (upload) receivedAt.set(m.id, upload.receivedAt);
      else missing.push(m.id);
    }
    if (missing.length > 0) {
      return fail(req, "Bazı fotoğraflar sunucuda yok. Yeniden gönder.", 409, { missing_media: missing });
    }

    // Links already sent stay valid only while this fingerprint stays the same.
    const contentSha = sha256Hex(
      JSON.stringify([body.property, { ...body.report, status: null }, parties, rooms, meters], (key, value) =>
        key === "received_at_server" ? undefined : value
      )
    );

    db.exec("BEGIN IMMEDIATE");
    try {
      db.prepare(
        `INSERT INTO properties (id, owner_id, label, address_text, city, floor_unit, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           label = excluded.label,
           address_text = excluded.address_text,
           city = excluded.city,
           floor_unit = excluded.floor_unit`
      ).run(
        body.property.id,
        user.userId,
        clampStr(body.property.label, 120),
        clampStr(body.property.address_text ?? "", 400),
        clampStr(body.property.city ?? "İstanbul", 80),
        clampStr(body.property.floor_unit ?? "", 120),
        nowIso
      );

      // Server controls status transitions: never accept client-forged 'approved'/'locked'.
      db.prepare(
        `INSERT INTO reports (id, property_id, kind, based_on, version, status, manifest_sha256, key_count, fixtures_json, tr_details_json, created_at, content_sha256)
         VALUES (?, ?, ?, ?, ?, 'draft', ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           kind = excluded.kind,
           based_on = excluded.based_on,
           version = excluded.version,
           manifest_sha256 = excluded.manifest_sha256,
           key_count = excluded.key_count,
           fixtures_json = excluded.fixtures_json,
           tr_details_json = excluded.tr_details_json,
           content_sha256 = excluded.content_sha256`
      ).run(
        body.report.id,
        body.property.id,
        body.report.kind,
        body.report.based_on ?? null,
        Math.max(1, Math.min(999, Math.floor(Number(body.report.version) || 1))),
        manifestSha,
        Math.max(0, Math.min(100, Math.floor(Number(body.report.key_count) || 0))),
        JSON.stringify((body.report.fixtures ?? []).slice(0, 100).map((f) => clampStr(f, 120))),
        JSON.stringify(body.report.tr_details ?? {}),
        nowIso,
        contentSha
      );

      // Reconcile child rows for this unlocked report so locally deleted items are removed
      // Check foreign ownership on every incoming child ID BEFORE upserting (prevents cross-report IDOR)
      const checkParty = db.prepare("SELECT report_id FROM parties WHERE id = ?");
      const checkRoom = db.prepare("SELECT report_id FROM rooms WHERE id = ?");
      const checkMedia = db.prepare(
        `SELECT rm.report_id, p.owner_id
         FROM media m
         JOIN rooms rm ON rm.id = m.room_id
         JOIN reports r ON r.id = rm.report_id
         JOIN properties p ON p.id = r.property_id
         WHERE m.id = ?`
      );
      const checkDamage = db.prepare(
        `SELECT rm.report_id
         FROM damages d
         JOIN media m ON m.id = d.media_id
         JOIN rooms rm ON rm.id = m.room_id
         WHERE d.id = ?`
      );
      const checkMeter = db.prepare("SELECT report_id FROM meters WHERE id = ?");

      for (const p of parties) {
        const existing = checkParty.get(p.id) as { report_id: string } | undefined;
        if (existing && existing.report_id !== body.report.id) {
          throw new Error("CHILD_ID_CONFLICT");
        }
      }
      for (const rm of rooms) {
        const existingRm = checkRoom.get(rm.id) as { report_id: string } | undefined;
        if (existingRm && existingRm.report_id !== body.report.id) {
          throw new Error("CHILD_ID_CONFLICT");
        }
        for (const m of rm.media ?? []) {
          const existingM = checkMedia.get(m.id) as { report_id: string; owner_id: string } | undefined;
          if (existingM && existingM.report_id !== body.report.id) {
            throw new Error("CHILD_ID_CONFLICT");
          }
        }
        for (const d of rm.damages ?? []) {
          const existingD = checkDamage.get(d.id) as { report_id: string } | undefined;
          if (existingD && existingD.report_id !== body.report.id) {
            throw new Error("CHILD_ID_CONFLICT");
          }
        }
      }
      for (const mt of meters) {
        const existingMt = checkMeter.get(mt.id) as { report_id: string } | undefined;
        if (existingMt && existingMt.report_id !== body.report.id) {
          throw new Error("CHILD_ID_CONFLICT");
        }
      }

      // Replace children cleanly inside the transaction (report is verified unlocked & owned)
      db.prepare("DELETE FROM parties WHERE report_id = ?").run(body.report.id);
      db.prepare("DELETE FROM meters WHERE report_id = ?").run(body.report.id);
      db.prepare("DELETE FROM rooms WHERE report_id = ?").run(body.report.id);

      const insertParty = db.prepare(
        "INSERT INTO parties (id, report_id, name, role, contact_hint) VALUES (?, ?, ?, ?, ?)"
      );
      for (const p of parties) {
        insertParty.run(p.id, body.report.id, clampStr(p.name, 120), p.role, clampStr(p.contact_hint ?? "", 160));
      }

      const insertRoom = db.prepare(
        "INSERT INTO rooms (id, report_id, name, sort) VALUES (?, ?, ?, ?)"
      );
      const insertMedia = db.prepare(
        `INSERT INTO media (id, room_id, step_key, kind, storage_path, sha256, captured_at_device, received_at_server, width, height)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      );
      const insertDamage = db.prepare(
        `INSERT INTO damages (id, media_id, shape_json, note, severity, existed_at_move_in)
         VALUES (?, ?, ?, ?, ?, ?)`
      );

      for (const rm of rooms) {
        insertRoom.run(rm.id, body.report.id, clampStr(rm.name, 80), Math.floor(Number(rm.sort) || 0));
        for (const m of rm.media ?? []) {
          const storagePath = `${user.userId}/${body.report.id}/${m.local_filename}`;
          insertMedia.run(
            m.id,
            rm.id,
            clampStr(m.step_key, 40),
            m.kind === "video" ? "video" : "photo",
            storagePath,
            m.sha256.toLowerCase(),
            clampStr(m.captured_at_device, 40),
            receivedAt.get(m.id) ?? nowIso,
            Math.max(1, Math.min(20000, Math.floor(Number(m.width) || 1200))),
            Math.max(1, Math.min(20000, Math.floor(Number(m.height) || 900)))
          );
        }
        for (const d of rm.damages ?? []) {
          // Only persist damages whose media_id exists inside THIS report (prevents cross-report/FK errors on carried move-in damages)
          if (!d.media_id || !reportMediaIds.has(d.media_id)) {
            continue;
          }
          insertDamage.run(
            d.id,
            d.media_id,
            JSON.stringify({
              centerX: clampUnit(d.shape?.centerX, 0.5),
              centerY: clampUnit(d.shape?.centerY, 0.5),
              radius: Math.max(0.03, Math.min(0.45, clampUnit(d.shape?.radius, 0.14))),
            }),
            clampStr(d.note ?? "", MAX_TEXT_LEN),
            d.severity,
            d.existed_at_move_in ? 1 : 0
          );
        }
      }

      const insertMeter = db.prepare(
        "INSERT INTO meters (id, report_id, kind, value, subscriber_no, media_id) VALUES (?, ?, ?, ?, ?, ?)"
      );
      for (const m of meters) {
        const safeMediaId = m.media_id && reportMediaIds.has(m.media_id) ? m.media_id : null;
        insertMeter.run(
          m.id,
          body.report.id,
          m.kind,
          clampStr(m.value ?? "", 60),
          clampStr(m.subscriber_no ?? "", 80),
          safeMediaId
        );
      }

      db.exec("COMMIT");
    } catch (innerErr) {
      try {
        db.exec("ROLLBACK");
      } catch {
        // already rolled back
      }
      if (innerErr instanceof Error && innerErr.message === "CHILD_ID_CONFLICT") {
        return fail(req, "Kayıt kimlik çakışması tespit edildi; yeni sürüm oluşturun.", 409);
      }
      throw innerErr;
    }

    return NextResponse.json({ synced: true, report_id: body.report.id, synced_at: nowIso });
  } catch {
    return fail(req, "Senkronizasyon başarısız oldu.", 500);
  }
}
