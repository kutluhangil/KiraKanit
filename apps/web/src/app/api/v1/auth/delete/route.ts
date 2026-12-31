import fs from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, revokeAppleRefreshToken } from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`auth-delete:${clientIpKey(req)}`, 5, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  try {
    const db = getDb();
    const row = db
      .prepare("SELECT email, apple_refresh_token FROM users WHERE id = ?")
      .get(user.userId) as { email: string | null; apple_refresh_token: string | null } | undefined;

    if (row?.apple_refresh_token) {
      await revokeAppleRefreshToken(row.apple_refresh_token);
    }

    // Delete database records atomically FIRST (including auth_otps PII)
    db.exec("BEGIN IMMEDIATE");
    try {
      const emailToPurge = (row?.email ?? user.email).trim().toLowerCase();
      if (emailToPurge) {
        db.prepare("DELETE FROM auth_otps WHERE email = ?").run(emailToPurge);
      }
      // Deleting user cascades sessions, properties, reports, parties, rooms, media, damages, meters, approvals, invites
      db.prepare("DELETE FROM users WHERE id = ?").run(user.userId);
      db.exec("COMMIT");
    } catch (innerErr) {
      try {
        db.exec("ROLLBACK");
      } catch {
        // already rolled back
      }
      throw innerErr;
    }

    // Delete user media directory on disk after DB commit succeeds
    const root = path.resolve(getMediaRoot());
    const userDir = path.resolve(root, user.userId);
    if (userDir.startsWith(root + path.sep) && fs.existsSync(userDir)) {
      fs.rmSync(userDir, { recursive: true, force: true });
    }

    return NextResponse.json({ deleted: true, deleted_at: new Date().toISOString() });
  } catch {
    return NextResponse.json({ error: "Hesap silme sırasında hata oluştu." }, { status: 500 });
  }
}
