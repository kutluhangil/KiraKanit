import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { extractIpPrefix, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const MAX_INVITE_OTP_ATTEMPTS = 5;

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`web-approve:${clientIpKey(req)}`, 15, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { token, email, otp, decision, note } = (await req.json()) as {
      token?: string;
      email?: string;
      otp?: string;
      decision?: string;
      note?: string;
    };

    if (!token || !email || !otp || !["approved", "disputed"].includes(decision ?? "")) {
      return NextResponse.json({ error: "Eksik veya geçersiz onay bilgisi." }, { status: 400 });
    }
    if (decision === "disputed" && (!note || String(note).trim().length < 3)) {
      return NextResponse.json({ error: "İtiraz için kısa bir açıklama gerekli." }, { status: 400 });
    }

    const db = getDb();
    const tokenHash = sha256Hex(String(token));
    const invite = db
      .prepare(
        `SELECT id, report_id, party_id, otp_hash, otp_expires_at, otp_attempts, expires_at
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
        }
      | undefined;

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return NextResponse.json({ error: "Davet bağlantısı geçersiz veya süresi dolmuş." }, { status: 404 });
    }

    if (
      !invite.otp_hash ||
      invite.otp_attempts >= MAX_INVITE_OTP_ATTEMPTS ||
      (invite.otp_expires_at && new Date(invite.otp_expires_at).getTime() < Date.now())
    ) {
      return NextResponse.json(
        { error: "Doğrulama kodu geçersiz, kilitlenmiş veya süresi dolmuş. Yeni kod isteyin." },
        { status: 403 }
      );
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const otpHash = sha256Hex(`${normalizedEmail}:${String(otp).trim()}`);
    if (invite.otp_hash !== otpHash) {
      const nextAttempts = invite.otp_attempts + 1;
      if (nextAttempts >= MAX_INVITE_OTP_ATTEMPTS) {
        db.prepare(
          "UPDATE report_invites SET otp_attempts = ?, otp_hash = NULL, otp_expires_at = NULL WHERE id = ?"
        ).run(nextAttempts, invite.id);
      } else {
        db.prepare("UPDATE report_invites SET otp_attempts = ? WHERE id = ?").run(
          nextAttempts,
          invite.id
        );
      }
      const remaining = Math.max(0, MAX_INVITE_OTP_ATTEMPTS - nextAttempts);
      return NextResponse.json(
        {
          error:
            remaining > 0
              ? `Doğrulama kodu hatalı (kalan deneme: ${remaining}).`
              : "Çok fazla hatalı deneme nedeniyle doğrulama kodu iptal edildi; yeni kod isteyin.",
        },
        { status: 403 }
      );
    }

    const report = db
      .prepare("SELECT id, status, manifest_sha256 FROM reports WHERE id = ?")
      .get(invite.report_id) as
      | { id: string; status: string; manifest_sha256: string | null }
      | undefined;

    if (!report || !report.manifest_sha256) {
      return NextResponse.json({ error: "Tutanak manifest özeti eksik." }, { status: 409 });
    }
    if (report.status === "locked") {
      return NextResponse.json({ error: "Bu tutanak zaten kilitlenmiş." }, { status: 409 });
    }

    const ipPrefix = extractIpPrefix(
      req.headers.get("cf-connecting-ip") ?? req.headers.get("x-forwarded-for")
    );
    const nowIso = new Date().toISOString();
    const nextStatus = decision === "approved" ? "locked" : "disputed";

    db.exec("BEGIN IMMEDIATE");
    try {
      db.prepare(
        `INSERT INTO approvals (id, report_id, party_id, decision, note, verified_email, ip_prefix, manifest_sha256, decided_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
      ).run(
        crypto.randomUUID(),
        report.id,
        invite.party_id,
        decision!,
        decision === "disputed" ? String(note).trim() : null,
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

      db.prepare(
        "UPDATE report_invites SET used_at = ?, otp_hash = NULL, otp_expires_at = NULL, otp_attempts = 0 WHERE id = ?"
      ).run(nowIso, invite.id);

      db.exec("COMMIT");
    } catch (innerErr) {
      db.exec("ROLLBACK");
      throw innerErr;
    }

    return NextResponse.json({
      status: nextStatus,
      manifest_sha256: report.manifest_sha256,
      ip_prefix: ipPrefix,
      decided_at: nowIso,
    });
  } catch {
    return NextResponse.json({ error: "Onay kaydedilirken hata oluştu." }, { status: 500 });
  }
}
