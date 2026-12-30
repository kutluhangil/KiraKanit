import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { issueSession, verifyAppleIdentityToken } from "@/lib/crypto";
import { getDb } from "@/lib/db";

export async function POST(req: NextRequest) {
  try {
    const { id_token } = (await req.json()) as { id_token?: string };
    if (!id_token) {
      return NextResponse.json({ error: "Apple kimlik jetonu eksik." }, { status: 400 });
    }

    const claims = await verifyAppleIdentityToken(id_token);
    const db = getDb();
    const nowIso = new Date().toISOString();

    let user = db
      .prepare("SELECT id, email FROM users WHERE apple_sub = ?")
      .get(claims.sub) as { id: string; email: string | null } | undefined;

    if (!user && claims.email) {
      const byEmail = db
        .prepare("SELECT id, email FROM users WHERE email = ?")
        .get(claims.email.toLowerCase()) as { id: string; email: string } | undefined;
      if (byEmail) {
        db.prepare("UPDATE users SET apple_sub = ? WHERE id = ?").run(claims.sub, byEmail.id);
        user = byEmail;
      }
    }

    if (!user) {
      const id = crypto.randomUUID();
      const email = claims.email?.toLowerCase() ?? null;
      db.prepare("INSERT INTO users (id, email, apple_sub, created_at) VALUES (?, ?, ?, ?)").run(
        id,
        email,
        claims.sub,
        nowIso
      );
      user = { id, email };
    }

    const session = issueSession(user.id);
    return NextResponse.json({
      access_token: session.accessToken,
      expires_at: session.expiresAt,
      user: { id: user.id, email: user.email ?? "Apple hesabı" },
    });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : "Apple ile giriş doğrulanamadı." },
      { status: 401 }
    );
  }
}
