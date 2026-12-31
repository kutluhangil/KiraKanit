import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import {
  authenticateRequest,
  extractIpPrefix,
  isValidEmail,
  isValidId,
  randomTokenHex,
  sha256Hex,
} from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { fail } from "@/lib/errors";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `reports-share:${clientIpKey(req)}`, 20, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return fail(req, "Yetkisiz istek.", 401);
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
      return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
    }
    if (party_id && !isValidId(party_id)) {
      return fail(req, "Eksik veya geçersiz tutanak verisi.", 400);
    }
    const normalizedRecipient = recipient_email ? recipient_email.trim().toLowerCase() : null;
    if (normalizedRecipient && !isValidEmail(normalizedRecipient)) {
      return fail(req, "Geçerli bir e-posta adresi gir.", 400);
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
          `SELECT r.id, r.status, r.locked_at, r.manifest_sha256, r.content_sha256
           FROM reports r
           JOIN properties p ON p.id = r.property_id
           WHERE r.id = ? AND p.owner_id = ?`
        )
        .get(report_id, user.userId) as
        | { id: string; status: string; locked_at: string | null; manifest_sha256: string | null; content_sha256: string | null }
        | undefined;

      if (!report) {
        db.exec("ROLLBACK");
        return fail(req, "Tutanak bulunamadı.", 404);
      }
      if (report.status === "locked" || report.locked_at) {
        db.exec("ROLLBACK");
        return fail(req, "Kilitli tutanak yeniden gönderilemez.", 409);
      }

      // The link vouches for the content that was synced, so its fingerprint must be the synced one.
      if (report.manifest_sha256 !== normalizedManifest) {
        db.exec("ROLLBACK");
        return fail(req, "Eksik veya geçersiz tutanak verisi.", 409);
      }

      db.prepare("UPDATE reports SET status = 'sent' WHERE id = ?").run(report_id);
      db.prepare(
        `INSERT INTO report_invites (id, report_id, party_id, token_hash, recipient_email, expires_at, created_at, content_sha256, sender_email, sender_ip_prefix)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      ).run(
        crypto.randomUUID(),
        report_id,
        party_id ?? null,
        tokenHash,
        normalizedRecipient,
        expiresAt,
        now.toISOString(),
        report.content_sha256,
        user.email || null,
        extractIpPrefix(
          req.headers.get("cf-connecting-ip") ??
            (process.env.NODE_ENV !== "production" ? req.headers.get("x-forwarded-for") : null)
        )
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
    return fail(req, "Davet bağlantısı oluşturulamadı.", 500);
  }
}
