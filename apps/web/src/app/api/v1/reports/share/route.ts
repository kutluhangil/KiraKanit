import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import {
  authenticateRequest,
  isValidEmail,
  isValidId,
  randomTokenHex,
  sha256Hex,
} from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`reports-share:${clientIpKey(req)}`, 20, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  try {
    const { report_id, party_id, recipient_email, manifest_sha256 } = (await req.json()) as {
      report_id?: string;
      party_id?: string | null;
      recipient_email?: string | null;
      manifest_sha256?: string;
    };

    const normalizedManifest = (manifest_sha256 ?? "").trim().toLowerCase();
    if (!isValidId(report_id) || !/^[0-9a-f]{64}$/.test(normalizedManifest)) {
      return NextResponse.json({ error: "Geçersiz report_id veya manifest_sha256." }, { status: 400 });
    }
    if (party_id && !isValidId(party_id)) {
      return NextResponse.json({ error: "Geçersiz party_id." }, { status: 400 });
    }
    const normalizedRecipient = recipient_email ? recipient_email.trim().toLowerCase() : null;
    if (normalizedRecipient && !isValidEmail(normalizedRecipient)) {
      return NextResponse.json({ error: "Geçersiz alıcı e-posta adresi." }, { status: 400 });
    }

    const db = getDb();
    const rawToken = randomTokenHex(24);
    const tokenHash = sha256Hex(rawToken);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString();

    db.exec("BEGIN IMMEDIATE");
    try {
      const report = db
        .prepare(
          `SELECT r.id, r.status, r.locked_at
           FROM reports r
           JOIN properties p ON p.id = r.property_id
           WHERE r.id = ? AND p.owner_id = ?`
        )
        .get(report_id, user.userId) as
        | { id: string; status: string; locked_at: string | null }
        | undefined;

      if (!report) {
        db.exec("ROLLBACK");
        return NextResponse.json({ error: "Tutanak bulunamadı." }, { status: 404 });
      }
      if (report.status === "locked" || report.locked_at) {
        db.exec("ROLLBACK");
        return NextResponse.json({ error: "Kilitli tutanak yeniden gönderilemez." }, { status: 409 });
      }

      db.prepare("UPDATE reports SET status = 'sent', manifest_sha256 = ? WHERE id = ?").run(
        normalizedManifest,
        report_id
      );
      db.prepare(
        `INSERT INTO report_invites (id, report_id, party_id, token_hash, recipient_email, expires_at, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      ).run(
        crypto.randomUUID(),
        report_id,
        party_id ?? null,
        tokenHash,
        normalizedRecipient,
        expiresAt,
        now.toISOString()
      );
      db.exec("COMMIT");
    } catch (innerErr) {
      try {
        db.exec("ROLLBACK");
      } catch {
        // already rolled back
      }
      throw innerErr;
    }

    const baseUrl = (process.env.KIRAKANIT_WEB_BASE_URL ?? "https://kirakanit.kutluhangil.dev").replace(/\/$/, "");
    return NextResponse.json({
      share_url: `${baseUrl}/onay/${rawToken}`,
      expires_at: expiresAt,
      manifest_sha256: normalizedManifest,
    });
  } catch {
    return NextResponse.json({ error: "Davet bağlantısı oluşturulamadı." }, { status: 500 });
  }
}
