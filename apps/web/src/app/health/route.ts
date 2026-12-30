import { NextResponse } from "next/server";
import { getDb, getMediaRoot } from "@/lib/db";

export const dynamic = "force-dynamic";

export function GET() {
  try {
    const db = getDb();
    db.prepare("SELECT 1").get();
    getMediaRoot();
    return NextResponse.json(
      { status: "ok", service: "kirakanit-web", backend: "self-hosted-sqlite" },
      { status: 200, headers: { "cache-control": "no-store" } }
    );
  } catch {
    return NextResponse.json(
      { status: "error", service: "kirakanit-web" },
      { status: 503, headers: { "cache-control": "no-store" } }
    );
  }
}
