import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, randomTokenHex, sha256Hex } from "@/lib/crypto";
import { getDb } from "@/lib/db";

export async function POST(req: NextRequest) {
  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  try {
    const { report_id, party_id, recipient_email, manifest_sha256 } = (await req.json()) as {
      report_id?: string;
      party_id?: string | null;
      recipient_email?: string | null;
      manifest_sha256?: string;
    };

    if (!report_id || !manifest_sha256 || !/^[0-9a-f]{64}$/.test(manifest_sha256)) {
      return NextResponse.json({ error: "Geçersiz report_id veya manifest_sha256." }, { status: 400 });
    }

    const db = getDb();
    const report = db
      .prepare(
        `SELECT r.id, r.status
         FROM reports r
         JOIN properties p ON p.id = r.property_id
         WHERE r.id = ? AND p.owner_id = ?`
      )
      .get(report_id, user.userId) as { id: string; status: string } | undefined;

    if (!report) {
      return NextResponse.json({ error: "Tutanak bulunamadı." }, { status: 404 });
    }
    if (report.status === "locked") {
      return NextResponse.json({ error: "Kilitli tutanak yeniden gönderilemez." }, { status: 409 });
    }

    const rawToken = randomTokenHex(24);
    const tokenHash = sha256Hex(rawToken);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString();

    db.prepare("UPDATE reports SET status = 'sent', manifest_sha256 = ? WHERE id = ?").run(
      manifest_sha256,
      report_id
    );
    db.prepare(
      `INSERT INTO report_invites (id, report_id, party_id, token_hash, recipient_email, expires_at, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?)`
    ).run(
      crypto.randomUUID(),
      report_id,
      party_id ?? null,
      tokenHash,
      recipient_email ? recipient_email.trim().toLowerCase() : null,
      expiresAt,
      now.toISOString()
    );

    const baseUrl = (process.env.KIRAKANIT_WEB_BASE_URL ?? "https://kirakanit.kutluhangil.dev").replace(/\/$/, "");
    return NextResponse.json({
      share_url: `${baseUrl}/onay/${rawToken}`,
      expires_at: expiresAt,
      manifest_sha256,
    });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : "Davet bağlantısı oluşturulamadı." },
      { status: 500 }
    );
  }
}
