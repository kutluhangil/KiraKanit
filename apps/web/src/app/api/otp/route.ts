import { NextRequest, NextResponse } from "next/server";
import { randomOtp6, sendOtpEmail, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`web-otp:${clientIpKey(req)}`, 6, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { token, email } = (await req.json()) as { token?: string; email?: string };
    const normalizedEmail = String(email ?? "").trim().toLowerCase();
    if (!token || !normalizedEmail.includes("@")) {
      return NextResponse.json({ error: "Geçerli bir e-posta adresi gerekli." }, { status: 400 });
    }

    const db = getDb();
    const tokenHash = sha256Hex(String(token));
    const invite = db
      .prepare("SELECT id, expires_at FROM report_invites WHERE token_hash = ?")
      .get(tokenHash) as { id: string; expires_at: string } | undefined;

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return NextResponse.json({ error: "Davet bağlantısı geçersiz veya süresi dolmuş." }, { status: 404 });
    }

    const otp = randomOtp6();
    const otpHash = sha256Hex(`${normalizedEmail}:${otp}`);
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
       SET otp_hash = ?, otp_expires_at = ?, otp_attempts = 0, recipient_email = ?
       WHERE id = ?`
    ).run(otpHash, otpExpiresAt, normalizedEmail, invite.id);

    return NextResponse.json({ sent: true, expires_at: otpExpiresAt });
  } catch {
    return NextResponse.json({ error: "Doğrulama kodu gönderilemedi." }, { status: 500 });
  }
}
