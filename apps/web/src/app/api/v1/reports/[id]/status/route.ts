import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest } from "@/lib/crypto";
import { getDb } from "@/lib/db";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  const { id } = await params;
  const db = getDb();
  const report = db
    .prepare(
      `SELECT r.id, r.status, r.locked_at, r.manifest_sha256, r.version
       FROM reports r
       JOIN properties p ON p.id = r.property_id
       WHERE r.id = ? AND p.owner_id = ?`
    )
    .get(id, user.userId) as
    | {
        id: string;
        status: string;
        locked_at: string | null;
        manifest_sha256: string | null;
        version: number;
      }
    | undefined;

  if (!report) {
    return NextResponse.json({ error: "Tutanak sunucuda bulunamadı." }, { status: 404 });
  }

  const approvals = db
    .prepare(
      `SELECT id, decision, note, verified_email, ip_prefix, manifest_sha256, decided_at
       FROM approvals WHERE report_id = ? ORDER BY decided_at ASC`
    )
    .all(report.id);

  return NextResponse.json({
    report_id: report.id,
    status: report.status,
    locked_at: report.locked_at,
    manifest_sha256: report.manifest_sha256,
    version: report.version,
    approvals,
  });
}
