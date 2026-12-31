import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { NextRequest, NextResponse } from "next/server";
import {
  authenticateRequest,
  detectAllowedMediaMagic,
  isValidId,
  isValidMediaFilename,
  sha256Hex,
} from "@/lib/crypto";
import { getDb, getMediaRoot } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

const MAX_UPLOAD_BYTES = 50 * 1024 * 1024; // 50 MB (<=60s video or raw photo)

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(`media-upload:${clientIpKey(req)}`, 120, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz yükleme." }, { status: 401 });
  }

  const reportId = (req.headers.get("x-kirakanit-report-id") ?? "").trim();
  const filename = (req.headers.get("x-kirakanit-filename") ?? "").trim();
  const expectedSha = (req.headers.get("x-kirakanit-sha256") ?? "").trim().toLowerCase();

  if (!isValidId(reportId) || !isValidMediaFilename(filename) || !/^[0-9a-f]{64}$/.test(expectedSha)) {
    return NextResponse.json({ error: "Geçersiz medya üst bilgisi veya dosya adı." }, { status: 400 });
  }

  // Enforce ownership and lock immutability if report already exists in SQLite
  const db = getDb();
  const existingRep = db
    .prepare(
      `SELECT r.status, r.locked_at, p.owner_id
       FROM reports r
       JOIN properties p ON p.id = r.property_id
       WHERE r.id = ?`
    )
    .get(reportId) as { status: string; locked_at: string | null; owner_id: string } | undefined;

  if (existingRep) {
    if (existingRep.owner_id !== user.userId) {
      return NextResponse.json({ error: "Bu tutanak başka bir hesaba ait." }, { status: 403 });
    }
    if (existingRep.status === "locked" || existingRep.locked_at) {
      return NextResponse.json(
        { error: "Kilitli tutanağa yeni medya yüklenemez veya üzerine yazılamaz." },
        { status: 409 }
      );
    }
  }

  const contentLengthHeader = req.headers.get("content-length");
  if (contentLengthHeader) {
    const declared = Number(contentLengthHeader);
    if (!Number.isFinite(declared) || declared <= 0 || declared > MAX_UPLOAD_BYTES) {
      return NextResponse.json({ error: "Medya boyutu geçersiz (en fazla 50 MB)." }, { status: 413 });
    }
  }

  const root = path.resolve(getMediaRoot());
  const ownerRoot = path.resolve(root, user.userId);
  const relPath = path.join(user.userId, reportId, filename);
  const fullPath = path.resolve(root, relPath);
  if (!fullPath.startsWith(ownerRoot + path.sep)) {
    return NextResponse.json({ error: "Geçersiz depolama yolu." }, { status: 400 });
  }

  // Prevent overwriting existing physical evidence with different content
  if (fs.existsSync(fullPath)) {
    const existingSha = sha256Hex(fs.readFileSync(fullPath));
    if (existingSha === expectedSha) {
      return NextResponse.json({
        storage_path: relPath,
        sha256: existingSha,
        received_at_server: new Date().toISOString(),
      });
    }
    return NextResponse.json(
      { error: "Aynı dosya adı farklı içerikle üzerine yazılamaz." },
      { status: 409 }
    );
  }

  if (!req.body) {
    return NextResponse.json({ error: "Boş medya gövdesi." }, { status: 400 });
  }

  fs.mkdirSync(path.dirname(fullPath), { recursive: true });
  const tempPath = `${fullPath}.tmp-${crypto.randomBytes(6).toString("hex")}`;
  const writeStream = fs.createWriteStream(tempPath, { mode: 0o600 });
  const hash = crypto.createHash("sha256");
  const headerChunks: Buffer[] = [];
  let headerBytes = 0;
  let totalBytes = 0;

  try {
    const reader = req.body.getReader();
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!value || value.byteLength === 0) continue;

      totalBytes += value.byteLength;
      if (totalBytes > MAX_UPLOAD_BYTES) {
        await reader.cancel();
        writeStream.destroy();
        fs.rmSync(tempPath, { force: true });
        return NextResponse.json({ error: "Medya boyutu geçersiz (en fazla 50 MB)." }, { status: 413 });
      }

      const buf = Buffer.from(value.buffer, value.byteOffset, value.byteLength);
      if (headerBytes < 16) {
        const take = buf.subarray(0, Math.min(buf.length, 16 - headerBytes));
        headerChunks.push(take);
        headerBytes += take.length;
      }
      hash.update(buf);
      if (!writeStream.write(buf)) {
        await new Promise<void>((resolve, reject) => {
          writeStream.once("drain", resolve);
          writeStream.once("error", reject);
        });
      }
    }

    await new Promise<void>((resolve, reject) => {
      writeStream.once("finish", resolve);
      writeStream.once("error", reject);
      writeStream.end();
    });

    if (totalBytes === 0) {
      fs.rmSync(tempPath, { force: true });
      return NextResponse.json({ error: "Boş medya gövdesi." }, { status: 400 });
    }

    const detectedType = detectAllowedMediaMagic(Buffer.concat(headerChunks));
    if (!detectedType) {
      fs.rmSync(tempPath, { force: true });
      return NextResponse.json(
        { error: "Yalnızca JPEG, PNG, WebP veya MP4/MOV medya dosyaları kabul edilir." },
        { status: 415 }
      );
    }

    const actualSha = hash.digest("hex");
    if (actualSha !== expectedSha) {
      fs.rmSync(tempPath, { force: true });
      return NextResponse.json(
        { error: "SHA-256 bütünlük doğrulaması eşleşmedi." },
        { status: 422 }
      );
    }

    fs.renameSync(tempPath, fullPath);
    return NextResponse.json({
      storage_path: relPath,
      sha256: actualSha,
      received_at_server: new Date().toISOString(),
    });
  } catch {
    writeStream.destroy();
    fs.rmSync(tempPath, { force: true });
    return NextResponse.json({ error: "Medya kaydedilirken hata oluştu." }, { status: 500 });
  }
}
