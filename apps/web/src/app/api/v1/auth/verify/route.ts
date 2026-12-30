import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { issueSession, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";

export async function POST(req: NextRequest) {
  try {
    const { email, code } = (await req.json()) as { email?: string; code?: string };
    const normalized = String(email ?? "").trim().toLowerCase();
    const trimmed = String(code ?? "").trim();
    if (!normalized.includes("@") || trimmed.length < 6) {
      return NextResponse.json({ error: "E-posta ve 6 haneli doğrulama kodu gerekli." }, { status: 400 });
    }

    const db = getDb();
    const otpHash = sha256Hex(`${normalized}:${trimmed}`);
    const otpRow = db
      .prepare(
        `SELECT id, expires_at, used_at FROM auth_otps
         WHERE email = ? AND otp_hash = ?
         ORDER BY created_at DESC LIMIT 1`
      )
      .get(normalized, otpHash) as
      | { id: string; expires_at: string; used_at: string | null }
      | undefined;

    if (!otpRow || otpRow.used_at || new Date(otpRow.expires_at).getTime() < Date.now()) {
      return NextResponse.json({ error: "Doğrulama kodu geçersiz veya süresi dolmuş." }, { status: 403 });
    }

    const nowIso = new Date().toISOString();
    db.prepare("UPDATE auth_otps SET used_at = ? WHERE id = ?").run(nowIso, otpRow.id);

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
