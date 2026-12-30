import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest } from "@/lib/crypto";
import { getDb } from "@/lib/db";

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

export async function POST(req: NextRequest) {
  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  try {
    const body = (await req.json()) as SyncPayload;
    if (!body?.property?.id || !body?.report?.id || !/^[0-9a-f]{64}$/.test(body.report.manifest_sha256 ?? "")) {
      return NextResponse.json({ error: "Eksik veya geçersiz tutanak verisi." }, { status: 400 });
    }

    const db = getDb();
    const nowIso = new Date().toISOString();

    // Check ownership if property/report already exists
    const existingProp = db
      .prepare("SELECT owner_id FROM properties WHERE id = ?")
      .get(body.property.id) as { owner_id: string } | undefined;
    if (existingProp && existingProp.owner_id !== user.userId) {
      return NextResponse.json({ error: "Bu mülk başka bir hesaba ait." }, { status: 403 });
    }

    const existingRep = db
      .prepare("SELECT status, locked_at FROM reports WHERE id = ?")
      .get(body.report.id) as { status: string; locked_at: string | null } | undefined;
    if (existingRep && (existingRep.status === "locked" || existingRep.locked_at)) {
      return NextResponse.json(
        { error: "Kilitli tutanak değiştirilemez; yeni sürüm oluşturun." },
        { status: 409 }
      );
    }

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
        body.property.label,
        body.property.address_text ?? "",
        body.property.city ?? "İstanbul",
        body.property.floor_unit ?? "",
        nowIso
      );

      db.prepare(
        `INSERT INTO reports (id, property_id, kind, based_on, version, status, manifest_sha256, key_count, fixtures_json, tr_details_json, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           kind = excluded.kind,
           based_on = excluded.based_on,
           version = excluded.version,
           status = excluded.status,
           manifest_sha256 = excluded.manifest_sha256,
           key_count = excluded.key_count,
           fixtures_json = excluded.fixtures_json,
           tr_details_json = excluded.tr_details_json`
      ).run(
        body.report.id,
        body.property.id,
        body.report.kind,
        body.report.based_on ?? null,
        body.report.version ?? 1,
        body.report.status === "locked" ? "draft" : body.report.status ?? "draft",
        body.report.manifest_sha256,
        body.report.key_count ?? 0,
        JSON.stringify(body.report.fixtures ?? []),
        JSON.stringify(body.report.tr_details ?? {}),
        nowIso
      );

      const upsertParty = db.prepare(
        `INSERT INTO parties (id, report_id, name, role, contact_hint)
         VALUES (?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET name = excluded.name, role = excluded.role, contact_hint = excluded.contact_hint`
      );
      for (const p of body.parties ?? []) {
        upsertParty.run(p.id, body.report.id, p.name, p.role, p.contact_hint ?? "");
      }

      const upsertRoom = db.prepare(
        `INSERT INTO rooms (id, report_id, name, sort)
         VALUES (?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET name = excluded.name, sort = excluded.sort`
      );
      const upsertMedia = db.prepare(
        `INSERT INTO media (id, room_id, step_key, kind, storage_path, sha256, captured_at_device, received_at_server, width, height)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           step_key = excluded.step_key,
           storage_path = excluded.storage_path,
           sha256 = excluded.sha256`
      );
      const upsertDamage = db.prepare(
        `INSERT INTO damages (id, media_id, shape_json, note, severity, existed_at_move_in)
         VALUES (?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET
           shape_json = excluded.shape_json,
           note = excluded.note,
           severity = excluded.severity,
           existed_at_move_in = excluded.existed_at_move_in`
      );

      for (const rm of body.rooms ?? []) {
        upsertRoom.run(rm.id, body.report.id, rm.name, rm.sort ?? 0);
        for (const m of rm.media ?? []) {
          const safeFile = m.local_filename.replace(/[^a-zA-Z0-9._-]/g, "");
          const storagePath = `${user.userId}/${body.report.id}/${safeFile}`;
          upsertMedia.run(
            m.id,
            rm.id,
            m.step_key,
            m.kind === "video" ? "video" : "photo",
            storagePath,
            m.sha256.toLowerCase(),
            m.captured_at_device,
            m.received_at_server ?? nowIso,
            m.width ?? 1200,
            m.height ?? 900
          );
        }
        for (const d of rm.damages ?? []) {
          upsertDamage.run(
            d.id,
            d.media_id,
            JSON.stringify(d.shape ?? { centerX: 0.5, centerY: 0.5, radius: 0.14 }),
            d.note ?? "",
            d.severity,
            d.existed_at_move_in ? 1 : 0
          );
        }
      }

      const upsertMeter = db.prepare(
        `INSERT INTO meters (id, report_id, kind, value, subscriber_no, media_id)
         VALUES (?, ?, ?, ?, ?, ?)
         ON CONFLICT(id) DO UPDATE SET value = excluded.value, subscriber_no = excluded.subscriber_no, media_id = excluded.media_id`
      );
      for (const m of body.meters ?? []) {
        upsertMeter.run(m.id, body.report.id, m.kind, m.value ?? "", m.subscriber_no ?? "", m.media_id ?? null);
      }

      db.exec("COMMIT");
    } catch (innerErr) {
      db.exec("ROLLBACK");
      throw innerErr;
    }

    return NextResponse.json({ synced: true, report_id: body.report.id, synced_at: nowIso });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : "Senkronizasyon başarısız oldu." },
      { status: 500 }
    );
  }
}
