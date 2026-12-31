import { NextRequest, NextResponse } from "next/server";
import { hashOtp, isValidEmail, randomOtp6, sendOtpEmail, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`web-otp:${clientIpKey(req)}`, 6, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { token, email } = (await req.json()) as { token?: string; email?: string };
    const normalizedEmail = String(email ?? "").trim().toLowerCase();
    if (!token || typeof token !== "string" || !isValidEmail(normalizedEmail)) {
      return NextResponse.json({ error: "Geçerli bir e-posta adresi gerekli." }, { status: 400 });
    }

    const emailRl = checkRateLimit(`web-otp-email:${normalizedEmail}`, 4, 15 * 60 * 1000);
    if (!emailRl.allowed) return emailRl.response;

    const db = getDb();
    const tokenHash = sha256Hex(token);
    const tokenRl = checkRateLimit(`web-otp-token:${tokenHash}`, 5, 15 * 60 * 1000);
    if (!tokenRl.allowed) return tokenRl.response;

    const invite = db
      .prepare(
        `SELECT ri.id, ri.expires_at, ri.used_at, ri.recipient_email, r.status, r.locked_at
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
          status: string;
          locked_at: string | null;
        }
      | undefined;

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return NextResponse.json({ error: "Davet bağlantısı geçersiz veya süresi dolmuş." }, { status: 404 });
    }
    if (invite.used_at || invite.status === "locked" || invite.locked_at) {
      return NextResponse.json({ error: "Bu davet bağlantısı zaten kullanılmış veya tutanak kilitlenmiş." }, { status: 409 });
    }
    if (invite.recipient_email && invite.recipient_email.toLowerCase() !== normalizedEmail) {
      return NextResponse.json(
        { error: "Bu davet bağlantısı farklı bir e-posta adresine tanımlanmış." },
        { status: 403 }
      );
    }

    const otp = randomOtp6();
    const otpHash = hashOtp(invite.id, normalizedEmail, otp);
    const otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();

    const mail = await sendOtpEmail(
      normalizedEmail,
      "KiraKanıt · Tek Kullanımlık Onay Kodunuz",
      `Kira teslim tutanağı tek kullanımlık onay kodunuz: ${otp} (10 dakika geçerlidir).`
    );
    if (!mail.ok) {
      return NextResponse.json({ error: mail.error }, { status: mail.status });
    }

    db.prepare(
      `UPDATE report_invites
       SET otp_hash = ?, otp_expires_at = ?, otp_attempts = 0, recipient_email = COALESCE(recipient_email, ?)
       WHERE id = ? AND used_at IS NULL`
    ).run(otpHash, otpExpiresAt, normalizedEmail, invite.id);

    return NextResponse.json({ sent: true, expires_at: otpExpiresAt });
  } catch {
    return NextResponse.json({ error: "Doğrulama kodu gönderilemedi." }, { status: 500 });
  }
}
