import fs from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, sha256Hex } from "@/lib/crypto";
import { getMediaRoot } from "@/lib/db";

const MAX_UPLOAD_BYTES = 50 * 1024 * 1024; // 50 MB (<=60s video or raw photo)

function safeSegment(value: string): string {
  return value.replace(/[^a-zA-Z0-9._-]/g, "");
}

export async function POST(req: NextRequest) {
  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz yükleme." }, { status: 401 });
  }

  const reportId = safeSegment(req.headers.get("x-kirakanit-report-id") ?? "");
  const filename = safeSegment(req.headers.get("x-kirakanit-filename") ?? "");
  const expectedSha = (req.headers.get("x-kirakanit-sha256") ?? "").trim().toLowerCase();

  if (!reportId || !filename || !/^[0-9a-f]{64}$/.test(expectedSha)) {
    return NextResponse.json({ error: "Eksik medya üst bilgisi." }, { status: 400 });
  }

  const rawBuf = Buffer.from(await req.arrayBuffer());
  if (rawBuf.length === 0 || rawBuf.length > MAX_UPLOAD_BYTES) {
    return NextResponse.json({ error: "Medya boyutu geçersiz (en fazla 50 MB)." }, { status: 413 });
  }

  const actualSha = sha256Hex(rawBuf);
  if (actualSha !== expectedSha) {
    return NextResponse.json(
      { error: "SHA-256 bütünlük doğrulaması eşleşmedi." },
      { status: 422 }
    );
  }

  const relPath = path.join(user.userId, reportId, filename);
  const fullPath = path.join(getMediaRoot(), relPath);
  fs.mkdirSync(path.dirname(fullPath), { recursive: true });
  fs.writeFileSync(fullPath, rawBuf);

  const receivedAt = new Date().toISOString();
  return NextResponse.json({
    storage_path: relPath,
    sha256: actualSha,
    received_at_server: receivedAt,
  });
}
