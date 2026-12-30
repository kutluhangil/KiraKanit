import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { issueSession, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const MAX_OTP_ATTEMPTS = 5;

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`auth-verify:${clientIpKey(req)}`, 15, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { email, code } = (await req.json()) as { email?: string; code?: string };
    const normalized = String(email ?? "").trim().toLowerCase();
    const trimmed = String(code ?? "").trim();
    if (!normalized.includes("@") || trimmed.length < 6) {
      return NextResponse.json({ error: "E-posta ve 6 haneli doğrulama kodu gerekli." }, { status: 400 });
    }

    const db = getDb();
    const latestOtp = db
      .prepare(
        `SELECT id, otp_hash, expires_at, used_at, failed_attempts FROM auth_otps
         WHERE email = ?
         ORDER BY created_at DESC LIMIT 1`
      )
      .get(normalized) as
      | {
          id: string;
          otp_hash: string;
          expires_at: string;
          used_at: string | null;
          failed_attempts: number;
        }
      | undefined;

    if (
      !latestOtp ||
      latestOtp.used_at ||
      latestOtp.failed_attempts >= MAX_OTP_ATTEMPTS ||
      new Date(latestOtp.expires_at).getTime() < Date.now()
    ) {
      return NextResponse.json(
        { error: "Doğrulama kodu geçersiz, kilitlenmiş veya süresi dolmuş. Yeni kod isteyin." },
        { status: 403 }
      );
    }

    const otpHash = sha256Hex(`${normalized}:${trimmed}`);
    if (latestOtp.otp_hash !== otpHash) {
      const nextAttempts = latestOtp.failed_attempts + 1;
      db.prepare("UPDATE auth_otps SET failed_attempts = ? WHERE id = ?").run(
        nextAttempts,
        latestOtp.id
      );
      const remaining = Math.max(0, MAX_OTP_ATTEMPTS - nextAttempts);
      return NextResponse.json(
        {
          error:
            remaining > 0
              ? `Doğrulama kodu hatalı (kalan deneme: ${remaining}).`
              : "Çok fazla hatalı deneme nedeniyle kod iptal edildi; yeni kod isteyin.",
        },
        { status: 403 }
      );
    }

    const nowIso = new Date().toISOString();
    db.prepare("UPDATE auth_otps SET used_at = ? WHERE id = ?").run(nowIso, latestOtp.id);

    let user = db
      .prepare("SELECT id, email FROM users WHERE email = ?")
      .get(normalized) as { id: string; email: string } | undefined;

    if (!user) {
      const id = crypto.randomUUID();
      db.prepare("INSERT INTO users (id, email, created_at) VALUES (?, ?, ?)").run(
        id,
        normalized,
        nowIso
      );
      user = { id, email: normalized };
    }

    const session = issueSession(user.id);
    return NextResponse.json({
      access_token: session.accessToken,
      expires_at: session.expiresAt,
      user: { id: user.id, email: user.email },
    });
  } catch {
    return NextResponse.json({ error: "Doğrulama sırasında hata oluştu." }, { status: 500 });
  }
}
