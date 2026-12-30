import fs from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, verifyMediaSignature } from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const { id } = await params;
  const exp = req.nextUrl.searchParams.get("exp");
  const sig = req.nextUrl.searchParams.get("sig");

  const db = getDb();
  const row = db
    .prepare(
      `SELECT m.storage_path, m.kind, p.owner_id
       FROM media m
       JOIN rooms r ON r.id = m.room_id
       JOIN reports rep ON rep.id = r.report_id
       JOIN properties p ON p.id = rep.property_id
       WHERE m.id = ?`
    )
    .get(id) as { storage_path: string; kind: string; owner_id: string } | undefined;

  if (!row) {
    return NextResponse.json({ error: "Medya bulunamadı." }, { status: 404 });
  }

  const sigValid = verifyMediaSignature(id, exp, sig);
  const owner = !sigValid ? authenticateRequest(req) : null;
  if (!sigValid && owner?.userId !== row.owner_id) {
    return NextResponse.json({ error: "Erişim reddedildi veya bağlantının süresi doldu." }, { status: 403 });
  }

  const root = path.resolve(getMediaRoot());
  const fullPath = path.resolve(root, row.storage_path);
  if (!fullPath.startsWith(root + path.sep) || !fs.existsSync(fullPath)) {
    return NextResponse.json({ error: "Dosya diskte bulunamadı." }, { status: 404 });
  }

  const bytes = fs.readFileSync(fullPath);
  const contentType = row.kind === "video" || fullPath.endsWith(".mp4") ? "video/mp4" : "image/jpeg";
  return new NextResponse(bytes, {
    status: 200,
    headers: {
      "content-type": contentType,
      "cache-control": "private, max-age=300",
    },
  });
}
