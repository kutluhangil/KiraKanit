import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest, isValidId } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function GET(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> }
) {
  const rl = checkRateLimit(`reports-status:${clientIpKey(req)}`, 60, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return NextResponse.json({ error: "Yetkisiz istek." }, { status: 401 });
  }

  const { id } = await params;
  if (!isValidId(id)) {
    return NextResponse.json({ error: "Geçersiz tutanak kimliği." }, { status: 400 });
  }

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
      `SELECT a.id, a.decision, a.note, a.verified_email, a.ip_prefix, a.manifest_sha256, a.decided_at,
              pt.name AS party_name
       FROM approvals a
       LEFT JOIN parties pt ON pt.id = a.party_id
       WHERE a.report_id = ? ORDER BY a.decided_at ASC`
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
