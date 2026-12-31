import { NextRequest, NextResponse } from "next/server";
import { hashOtp, isValidEmail, randomOtp6, sendOtpEmail, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { fail } from "@/lib/errors";
import { langOf } from "@/lib/lang";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `web-otp:${clientIpKey(req)}`, 6, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { token, email } = (await req.json()) as { token?: string; email?: string };
    const normalizedEmail = String(email ?? "").trim().toLowerCase();
    if (!token || typeof token !== "string" || !isValidEmail(normalizedEmail)) {
      return fail(req, "Geçerli bir e-posta adresi gir.", 400);
    }

    const emailRl = checkRateLimit(req, `web-otp-email:${normalizedEmail}`, 4, 15 * 60 * 1000);
    if (!emailRl.allowed) return emailRl.response;

    const db = getDb();
    const tokenHash = sha256Hex(token);
    const tokenRl = checkRateLimit(req, `web-otp-token:${tokenHash}`, 5, 15 * 60 * 1000);
    if (!tokenRl.allowed) return tokenRl.response;

    const invite = db
      .prepare(
        `SELECT ri.id, ri.expires_at, ri.used_at, ri.recipient_email, ri.content_sha256, r.status, r.locked_at,
                r.content_sha256 AS current_content
         FROM report_invites ri
         JOIN reports r ON r.id = ri.report_id
         WHERE ri.token_hash = ?`
      )
      .get(tokenHash) as
      | {
          id: string;
          expires_at: string;
          used_at: string | null;
          recipient_email: string | null;
          content_sha256: string | null;
          current_content: string | null;
          status: string;
          locked_at: string | null;
        }
      | undefined;

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return fail(req, "Davet bağlantısı geçersiz veya süresi dolmuş.", 404);
    }
    if (invite.used_at || invite.status === "locked" || invite.locked_at) {
      return fail(req, "Bu davet bağlantısı zaten kullanılmış.", 409);
    }
    if (invite.content_sha256 !== invite.current_content) {
      return fail(req, "Tutanak bu bağlantı gönderildikten sonra değişti. Gönderenden yeni bağlantı iste.", 409);
    }
    if (invite.recipient_email && invite.recipient_email.toLowerCase() !== normalizedEmail) {
      return fail(req, "Bu davet bağlantısı farklı bir e-posta adresine gönderilmiş.", 403);
    }

    const otp = randomOtp6();
    const otpHash = hashOtp(invite.id, normalizedEmail, otp);
    const otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();

    const mail = await sendOtpEmail(normalizedEmail, otp, "approval", langOf(req.headers.get("accept-language")));
    if (!mail.ok) {
      return fail(req, "Doğrulama e-postası gönderilemedi. Biraz sonra yeniden dene.", mail.status);
    }

    db.prepare(
      `UPDATE report_invites
       SET otp_hash = ?, otp_expires_at = ?, otp_attempts = 0
       WHERE id = ? AND used_at IS NULL`
    ).run(otpHash, otpExpiresAt, invite.id);

    return NextResponse.json({ sent: true, expires_at: otpExpiresAt });
  } catch {
    return fail(req, "Doğrulama kodu gönderilemedi.", 500);
  }
}
