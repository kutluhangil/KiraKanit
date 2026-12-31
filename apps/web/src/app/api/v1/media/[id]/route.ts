import fs from "node:fs";
import path from "node:path";
import { Readable } from "node:stream";
import { NextRequest, NextResponse } from "next/server";
import sharp from "sharp";
import { authenticateRequest, isValidId, verifyMediaSignature } from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";
import { fail } from "@/lib/errors";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const PREVIEW_WIDTHS = new Set([480, 1280]);
sharp.concurrency(1);
sharp.cache(false);

/** A smaller copy, kept next to the original so it is deleted together with it. */
async function previewOf(original: string, width: number): Promise<Buffer> {
  const file = `${original}.w${width}.webp`;
  if (fs.existsSync(file)) return fs.promises.readFile(file);
  const preview = await sharp(original).rotate().resize({ width, withoutEnlargement: true }).webp({ quality: 78 }).toBuffer();
  await fs.promises.writeFile(file, preview, { mode: 0o600 });
  return preview;
}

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
  const rl = checkRateLimit(req, `media-get:${clientIpKey(req)}`, 3000, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const { id } = await params;
  if (!isValidId(id)) {
    return fail(req, "Geçersiz medya kimliği.", 400);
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
    return fail(req, "Medya bulunamadı.", 404);
  }

  const sigValid = verifyMediaSignature(id, exp, sig);
  const owner = !sigValid ? authenticateRequest(req) : null;
  if (!sigValid && owner?.userId !== row.owner_id) {
    return fail(req, "Erişim reddedildi veya bağlantının süresi doldu.", 403);
  }

  if (row.storage_path.includes("..")) {
    return fail(req, "Geçersiz depolama yolu.", 403);
  }

  const root = path.resolve(getMediaRoot());
  const ownerRoot = path.resolve(root, row.owner_id);
  const fullPath = path.resolve(root, row.storage_path);
  if (!fullPath.startsWith(ownerRoot + path.sep) || !fs.existsSync(fullPath)) {
    return fail(req, "Dosya diskte bulunamadı.", 404);
  }

  // Phones get a preview of each photo; the untouched original opens only on request.
  const width = Number(req.nextUrl.searchParams.get("w"));
  if (row.kind === "photo" && PREVIEW_WIDTHS.has(width)) {
    try {
      const preview = await previewOf(fullPath, width);
      return new NextResponse(new Uint8Array(preview), {
        headers: { "content-type": "image/webp", "cache-control": "private, max-age=900", "x-content-type-options": "nosniff" },
      });
    } catch {
      // Not decodable: fall through to the original bytes.
    }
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
