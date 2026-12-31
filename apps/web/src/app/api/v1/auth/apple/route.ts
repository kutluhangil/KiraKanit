import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import {
  exchangeAppleAuthorizationCode,
  issueSession,
  verifyAppleIdentityToken,
} from "@/lib/crypto";
import { cleanupExpiredAuthRecords, getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`auth-apple:${clientIpKey(req)}`, 15, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  try {
    const { id_token, nonce, authorization_code } = (await req.json()) as {
      id_token?: string;
      nonce?: string;
      authorization_code?: string;
    };
    if (!id_token || typeof id_token !== "string" || id_token.length > 8192) {
      return NextResponse.json({ error: "Apple kimlik jetonu eksik." }, { status: 400 });
    }

    const claims = await verifyAppleIdentityToken(id_token, typeof nonce === "string" ? nonce : undefined);
    const refreshToken =
      typeof authorization_code === "string" && authorization_code.trim().length > 0
        ? await exchangeAppleAuthorizationCode(authorization_code.trim())
        : null;

    const db = getDb();
    cleanupExpiredAuthRecords(db);
    const nowIso = new Date().toISOString();

    db.exec("BEGIN IMMEDIATE");
    try {
      let user = db
        .prepare("SELECT id, email FROM users WHERE apple_sub = ?")
        .get(claims.sub) as { id: string; email: string | null } | undefined;

      if (!user && claims.email && claims.emailVerified) {
        const byEmail = db
          .prepare("SELECT id, email, apple_sub FROM users WHERE email = ?")
          .get(claims.email.toLowerCase()) as
          | { id: string; email: string; apple_sub: string | null }
          | undefined;
        if (byEmail && !byEmail.apple_sub) {
          db.prepare(
            "UPDATE users SET apple_sub = ?, apple_refresh_token = COALESCE(?, apple_refresh_token) WHERE id = ? AND apple_sub IS NULL"
          ).run(claims.sub, refreshToken, byEmail.id);
          user = { id: byEmail.id, email: byEmail.email };
        }
      } else if (user && refreshToken) {
        db.prepare("UPDATE users SET apple_refresh_token = ? WHERE id = ?").run(
          refreshToken,
          user.id
        );
      }

      if (!user) {
        const id = crypto.randomUUID();
        const email = claims.emailVerified ? claims.email?.toLowerCase() ?? null : null;
        db.prepare(
          "INSERT INTO users (id, email, apple_sub, apple_refresh_token, created_at) VALUES (?, ?, ?, ?, ?)"
        ).run(id, email, claims.sub, refreshToken, nowIso);
        user = { id, email };
      }

      const session = issueSession(user.id);
      db.exec("COMMIT");

      return NextResponse.json({
        access_token: session.accessToken,
        expires_at: session.expiresAt,
        user: { id: user.id, email: user.email ?? "Apple hesabı" },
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
    return NextResponse.json({ error: "Apple ile giriş doğrulanamadı." }, { status: 401 });
  }
}
