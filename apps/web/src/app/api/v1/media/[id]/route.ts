import fs from "node:fs";
import path from "node:path";
import { Readable } from "node:stream";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, isValidId, verifyMediaSignature } from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

function contentTypeFor(kind: string, fullPath: string): string {
  const lower = fullPath.toLowerCase();
  if (kind === "video" || lower.endsWith(".mp4")) return "video/mp4";
  if (lower.endsWith(".mov")) return "video/quicktime";
  if (lower.endsWith(".png")) return "image/png";
  if (lower.endsWith(".webp")) return "image/webp";
  return "image/jpeg";
}

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const rl = checkRateLimit(`media-get:${clientIpKey(req)}`, 300, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const { id } = await params;
  if (!isValidId(id)) {
    return NextResponse.json({ error: "Geçersiz medya kimliği." }, { status: 400 });
  }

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

  if (row.storage_path.includes("..")) {
    return NextResponse.json({ error: "Geçersiz depolama yolu." }, { status: 403 });
  }

  const root = path.resolve(getMediaRoot());
  const ownerRoot = path.resolve(root, row.owner_id);
  const fullPath = path.resolve(root, row.storage_path);
  if (!fullPath.startsWith(ownerRoot + path.sep) || !fs.existsSync(fullPath)) {
    return NextResponse.json({ error: "Dosya diskte bulunamadı." }, { status: 404 });
  }

  const stat = fs.statSync(fullPath);
  const contentType = contentTypeFor(row.kind, fullPath);
  const commonHeaders: Record<string, string> = {
    "content-type": contentType,
    "cache-control": "private, no-store, max-age=0",
    "x-content-type-options": "nosniff",
    "content-security-policy": "default-src 'none'; sandbox",
    "accept-ranges": "bytes",
  };

  const rangeHeader = req.headers.get("range");
  if (rangeHeader && rangeHeader.startsWith("bytes=")) {
    const match = /^bytes=(\d*)-(\d*)$/.exec(rangeHeader.trim());
    if (match) {
      const start = match[1] ? Number(match[1]) : 0;
      const end = match[2] ? Math.min(Number(match[2]), stat.size - 1) : stat.size - 1;
      if (Number.isFinite(start) && Number.isFinite(end) && start >= 0 && start <= end && start < stat.size) {
        const stream = fs.createReadStream(fullPath, { start, end });
        return new NextResponse(Readable.toWeb(stream) as ReadableStream, {
          status: 206,
          headers: {
            ...commonHeaders,
            "content-range": `bytes ${start}-${end}/${stat.size}`,
            "content-length": String(end - start + 1),
          },
        });
      }
      return new NextResponse(null, {
        status: 416,
        headers: { ...commonHeaders, "content-range": `bytes */${stat.size}` },
      });
    }
  }

  const stream = fs.createReadStream(fullPath);
  return new NextResponse(Readable.toWeb(stream) as ReadableStream, {
    status: 200,
    headers: {
      ...commonHeaders,
      "content-length": String(stat.size),
    },
  });
}
