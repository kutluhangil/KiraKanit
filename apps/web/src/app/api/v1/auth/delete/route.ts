import fs from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest } from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";

export async function POST(req: NextRequest) {
  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  try {
    // Delete all user media files on disk
    const userDir = path.join(getMediaRoot(), user.userId);
    if (fs.existsSync(userDir)) {
      fs.rmSync(userDir, { recursive: true, force: true });
    }

    // Deleting user cascades sessions, properties, reports, rooms, media, damages, meters, approvals, invites
    const db = getDb();
    db.prepare("DELETE FROM users WHERE id = ?").run(user.userId);

    return NextResponse.json({ deleted: true, deleted_at: new Date().toISOString() });
  } catch {
    return NextResponse.json({ error: "Hesap silme sırasında hata oluştu." }, { status: 500 });
  }
}
