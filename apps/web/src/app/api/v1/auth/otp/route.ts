import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { randomOtp6, sendOtpEmail, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";

export async function POST(req: NextRequest) {
  try {
    const { email } = (await req.json()) as { email?: string };
    const normalized = String(email ?? "").trim().toLowerCase();
    if (!normalized || !normalized.includes("@")) {
      return NextResponse.json({ error: "Geçerli bir e-posta adresi girin." }, { status: 400 });
    }

    const otp = randomOtp6();
    const otpHash = sha256Hex(`${normalized}:${otp}`);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 10 * 60 * 1000).toISOString();

    const mail = await sendOtpEmail(
      normalized,
      "KiraKanıt · Tek Kullanımlık Giriş Kodunuz",
      `KiraKanıt hesabınıza giriş kodunuz: ${otp} (10 dakika geçerlidir).`
    );
    if (!mail.ok) {
      return NextResponse.json({ error: mail.error }, { status: mail.status });
    }

    const db = getDb();
    db.prepare(
      `INSERT INTO auth_otps (id, email, otp_hash, expires_at, created_at)
       VALUES (?, ?, ?, ?, ?)`
    ).run(crypto.randomUUID(), normalized, otpHash, expiresAt, now.toISOString());

    return NextResponse.json({ sent: true, expires_at: expiresAt });
  } catch {
    return NextResponse.json({ error: "Giriş kodu gönderilemedi." }, { status: 500 });
  }
}
