import { NextRequest, NextResponse } from "next/server";
import { authenticateRequest } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { fail } from "@/lib/errors";
import { checkRateLimit, clientIpKey } from "@/lib/rateLimit";

export async function POST(req: NextRequest) {
  const rl = checkRateLimit(req, `auth-logout:${clientIpKey(req)}`, 30, 10 * 60 * 1000);
  if (!rl.allowed) return rl.response;

  const user = authenticateRequest(req);
  if (!user) {
    return fail(req, "Yetkisiz istek.", 401);
  }

  let revokeAll = false;
  try {
    const body = (await req.json()) as { all?: boolean };
    revokeAll = body?.all === true;
  } catch {
    // Empty body is valid
  }

  const db = getDb();
  if (revokeAll) {
    db.prepare("DELETE FROM sessions WHERE user_id = ?").run(user.userId);
  } else {
    db.prepare("DELETE FROM sessions WHERE token_hash = ?").run(user.tokenHash);
  }

  return NextResponse.json({ signed_out: true });
}
