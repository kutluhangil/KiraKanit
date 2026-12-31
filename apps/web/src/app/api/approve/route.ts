import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { extractIpPrefix, isValidEmail, sha256Hex, verifyOtpHash } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { fail } from "@/lib/errors";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const MAX_INVITE_OTP_ATTEMPTS = 5;

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `web-approve:${clientIpKey(req)}`, 15, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { token, email, otp, decision, note } = (await req.json()) as {
      token?: string;
      email?: string;
      otp?: string;
      decision?: string;
      note?: string;
    };

    const normalizedEmail = String(email ?? "").trim().toLowerCase();
    const trimmedOtp = String(otp ?? "").trim();
    const trimmedNote = String(note ?? "").trim().slice(0, 2000);

    if (
      !token ||
      typeof token !== "string" ||
      !isValidEmail(normalizedEmail) ||
      !/^\d{6}$/.test(trimmedOtp) ||
      !["approved", "disputed"].includes(decision ?? "")
    ) {
      return fail(req, "Eksik veya geçersiz onay bilgisi.", 400);
    }
    if (decision === "disputed" && trimmedNote.length < 3) {
      return fail(req, "İtiraz için kısa bir açıklama gerekli.", 400);
    }

    const db = getDb();
    const tokenHash = sha256Hex(token);
    const ipPrefix = extractIpPrefix(
      req.headers.get("cf-connecting-ip") ??
        (process.env.NODE_ENV !== "production" ? req.headers.get("x-forwarded-for") : null)
    );
    const nowIso = new Date().toISOString();
    const nextStatus = decision === "approved" ? "locked" : "disputed";

    db.exec("BEGIN IMMEDIATE");
    try {
      const invite = db
        .prepare(
          `SELECT id, report_id, party_id, otp_hash, otp_expires_at, otp_attempts, expires_at, used_at, recipient_email,
                  content_sha256, sender_email, sender_ip_prefix, created_at
           FROM report_invites WHERE token_hash = ?`
        )
        .get(tokenHash) as
        | {
            id: string;
            report_id: string;
            party_id: string | null;
            otp_hash: string | null;
            otp_expires_at: string | null;
            otp_attempts: number;
            expires_at: string;
            used_at: string | null;
            recipient_email: string | null;
            content_sha256: string | null;
            sender_email: string | null;
            sender_ip_prefix: string | null;
            created_at: string;
          }
        | undefined;

      if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
        db.exec("ROLLBACK");
        return fail(req, "Davet bağlantısı geçersiz veya süresi dolmuş.", 404);
      }
      if (invite.used_at) {
        db.exec("ROLLBACK");
        return fail(req, "Bu davet bağlantısı zaten kullanılmış.", 409);
      }
      if (invite.recipient_email && invite.recipient_email.toLowerCase() !== normalizedEmail) {
        db.exec("ROLLBACK");
        return fail(req, "Bu davet bağlantısı farklı bir e-posta adresine gönderilmiş.", 403);
      }

      if (
        !invite.otp_hash ||
        invite.otp_attempts >= MAX_INVITE_OTP_ATTEMPTS ||
        (invite.otp_expires_at && new Date(invite.otp_expires_at).getTime() < Date.now())
      ) {
        db.exec("ROLLBACK");
        return fail(req, "Doğrulama kodu geçersiz veya süresi dolmuş. Yeni kod iste.", 403);
      }

      if (!verifyOtpHash(invite.id, normalizedEmail, trimmedOtp, invite.otp_hash)) {
        const nextAttempts = invite.otp_attempts + 1;
        if (nextAttempts >= MAX_INVITE_OTP_ATTEMPTS) {
          db.prepare(
            "UPDATE report_invites SET otp_attempts = otp_attempts + 1, otp_hash = NULL, otp_expires_at = NULL WHERE id = ?"
          ).run(invite.id);
        } else {
          db.prepare("UPDATE report_invites SET otp_attempts = otp_attempts + 1 WHERE id = ?").run(
            invite.id
          );
        }
        db.exec("COMMIT");
        const remaining = Math.max(0, MAX_INVITE_OTP_ATTEMPTS - nextAttempts);
        return fail(req, "Doğrulama kodu hatalı.", 403, { remaining });
      }

      const report = db
        .prepare("SELECT id, status, locked_at, manifest_sha256, content_sha256 FROM reports WHERE id = ?")
        .get(invite.report_id) as
        | { id: string; status: string; locked_at: string | null; manifest_sha256: string | null; content_sha256: string | null }
        | undefined;

      if (!report || !report.manifest_sha256) {
        db.exec("ROLLBACK");
        return fail(req, "Eksik veya geçersiz tutanak verisi.", 409);
      }
      if (report.status === "locked" || report.locked_at) {
        db.exec("ROLLBACK");
        return fail(req, "Bu tutanak zaten kilitlenmiş.", 409);
      }

      if (report.content_sha256 !== invite.content_sha256) {
        db.exec("ROLLBACK");
        return fail(req, "Tutanak bu bağlantı gönderildikten sonra değişti. Gönderenden yeni bağlantı iste.", 409);
      }

      const consume = db
        .prepare(
          "UPDATE report_invites SET used_at = ?, otp_hash = NULL, otp_expires_at = NULL, otp_attempts = 0 WHERE id = ? AND used_at IS NULL"
        )
        .run(nowIso, invite.id);
      if (Number(consume.changes) !== 1) {
        db.exec("ROLLBACK");
        return fail(req, "Bu davet bağlantısı zaten kullanılmış.", 409);
      }

      const insertApproval = db.prepare(
        `INSERT INTO approvals (id, report_id, party_id, decision, note, verified_email, ip_prefix, manifest_sha256, decided_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
      );
      // Sending the link is the sender's own approval, dated to the moment of sending.
      if (decision === "approved" && invite.sender_email) {
        const others = db
          .prepare("SELECT id FROM parties WHERE report_id = ? AND id IS NOT ?")
          .all(report.id, invite.party_id) as Array<{ id: string }>;
        insertApproval.run(
          crypto.randomUUID(),
          report.id,
          invite.party_id && others.length === 1 ? others[0].id : null,
          "approved",
          null,
          invite.sender_email,
          invite.sender_ip_prefix ?? "unknown",
          report.manifest_sha256,
          invite.created_at
        );
      }
      insertApproval.run(
        crypto.randomUUID(),
        report.id,
        invite.party_id,
        decision!,
        decision === "disputed" ? trimmedNote : null,
        normalizedEmail,
        ipPrefix,
        report.manifest_sha256,
        nowIso
      );

      if (decision === "approved") {
        db.prepare("UPDATE reports SET status = 'locked', locked_at = ? WHERE id = ?").run(
          nowIso,
          report.id
        );
      } else {
        db.prepare("UPDATE reports SET status = 'disputed' WHERE id = ?").run(report.id);
      }

      db.exec("COMMIT");
      return NextResponse.json({
        status: nextStatus,
        manifest_sha256: report.manifest_sha256,
        ip_prefix: ipPrefix,
        decided_at: nowIso,
      });
    } catch (innerErr) {
      try {
        db.exec("ROLLBACK");
      } catch {
        // already rolled back
      }
      throw innerErr;
    }
  } catch {
    return fail(req, "Onay kaydedilirken hata oluştu.", 500);
  }
}
