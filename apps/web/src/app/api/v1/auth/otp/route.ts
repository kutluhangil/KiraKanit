import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { hashOtp, isValidEmail, randomOtp6, sendOtpEmail } from "@/lib/crypto";
import { cleanupExpiredAuthRecords, getDb } from "@/lib/db";
import { fail } from "@/lib/errors";
import { langOf } from "@/lib/lang";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `auth-otp:${clientIpKey(req)}`, 5, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { email } = (await req.json()) as { email?: string };
    const normalized = String(email ?? "").trim().toLowerCase();
    if (!isValidEmail(normalized)) {
      return fail(req, "Geçerli bir e-posta adresi gir.", 400);
    }

    const emailRl = checkRateLimit(req, `auth-otp-email:${normalized}`, 4, 15 * 60 * 1000);
    if (!emailRl.allowed) return emailRl.response;

    const otpId = crypto.randomUUID();
    const otp = randomOtp6();
    const otpHash = hashOtp(otpId, normalized, otp);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 10 * 60 * 1000).toISOString();

    const mail = await sendOtpEmail(normalized, otp, "sign-in", langOf(req.headers.get("accept-language")));
    if (!mail.ok) {
      return fail(req, "Doğrulama e-postası gönderilemedi. Biraz sonra yeniden dene.", mail.status);
    }

    const db = getDb();
    cleanupExpiredAuthRecords(db);
    db.prepare(
      `INSERT INTO auth_otps (id, email, otp_hash, expires_at, failed_attempts, created_at)
       VALUES (?, ?, ?, ?, 0, ?)`
    ).run(otpId, normalized, otpHash, expiresAt, now.toISOString());

    return NextResponse.json({ sent: true, expires_at: expiresAt });
  } catch {
    return fail(req, "Giriş kodu gönderilemedi.", 500);
  }
}
