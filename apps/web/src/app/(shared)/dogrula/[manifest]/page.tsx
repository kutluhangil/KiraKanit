import Link from "next/link";
import { APPROVAL } from "@/content/approval";
import { PATHS } from "@/content/site";
import { getDb } from "@/lib/db";
import { dateLabel, text } from "@/lib/labels";
import type { Lang } from "@/lib/lang";
import { DEMO_MANIFEST } from "@/lib/reportView";
import { pageLang, type Search } from "../../pageLang";

export const dynamic = "force-dynamic";

interface ReportRecord {
  kind: string;
  version: number;
  status: string;
  locked_at: string | null;
  created_at: string;
  city: string | null;
  media: number;
  approvals: number;
}

const DEMO: ReportRecord = {
  kind: "move_in",
  version: 1,
  status: "sent",
  locked_at: null,
  created_at: "2026-12-01T09:00:00Z",
  city: "Kadıköy, İstanbul",
  media: 36,
  approvals: 0,
};

function findRecord(manifest: string): ReportRecord | null {
  if (manifest === DEMO_MANIFEST) return DEMO;
  if (!/^[0-9a-f]{64}$/.test(manifest)) return null;
  return (
    (getDb()
      .prepare(
        `SELECT r.kind, r.version, r.status, r.locked_at, r.created_at, p.city,
                (SELECT COUNT(*) FROM media m JOIN rooms rm ON rm.id = m.room_id WHERE rm.report_id = r.id) AS media,
                (SELECT COUNT(*) FROM approvals a WHERE a.report_id = r.id) AS approvals
         FROM reports r
         JOIN properties p ON p.id = r.property_id
         WHERE r.manifest_sha256 = ?
         ORDER BY (r.status = 'locked') DESC, r.created_at ASC LIMIT 1`
      )
      .get(manifest) as ReportRecord | undefined) ?? null
  );
}

function statusText(lang: Lang, record: ReportRecord): string {
  if (record.status === "locked") return text(lang, "status_locked");
  if (record.status === "disputed") return text(lang, "status_disputed");
  return text(lang, record.status === "sent" ? "status_sent" : "status_draft");
}

export default async function VerifyPage({ params, searchParams }: { params: Promise<{ manifest: string }>; searchParams: Search }) {
  const asked = (await params).manifest.trim().toLowerCase();
  const manifest = asked === "demo" ? DEMO_MANIFEST : asked;
  const lang = await pageLang(searchParams);
  const copy = APPROVAL[lang];
  const record = findRecord(manifest);

  return (
    <main className="sheet" lang={lang}>
      <h1>{record ? copy.verifyTitle : copy.verifyMissingTitle}</h1>
      <p className="lead">{record === DEMO ? copy.verifyDemo : record ? copy.verifyBody : copy.verifyMissingBody}</p>
      <section className="card">
        <p className="hash">{manifest.slice(0, 64)}</p>
        {record && (
          <dl className="rows">
            {[
              [copy.verifyKind, `${text(lang, record.kind === "move_out" ? "report_kind_move_out" : "report_kind_move_in")}, ${copy.version(record.version)}`],
              [copy.verifyStatus, statusText(lang, record)],
              [copy.verifyCity, record.city],
              [copy.verifyReceived, dateLabel(lang, record.created_at, true)],
              [copy.verifyLocked, record.locked_at && dateLabel(lang, record.locked_at, true)],
              [copy.verifyMedia, String(record.media)],
              [copy.verifyApprovals, String(record.approvals)],
            ]
              .filter(([, value]) => value)
              .map(([label, value]) => (
                <div key={label}>
                  <dt>{label}</dt>
                  <dd>{value}</dd>
                </div>
              ))}
          </dl>
        )}
      </section>
      <p className="note">{text(lang, "legal_boundary")}</p>
      <Link className="link" href={PATHS[lang].home}>
        {copy.home}
      </Link>
    </main>
  );
}
