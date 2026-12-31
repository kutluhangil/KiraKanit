import Link from "next/link";
import { getDb } from "@/lib/db";

export const dynamic = "force-dynamic";

const DEMO_MANIFEST = "e8a4f2c90b7d14a51f7c8a2e4390d11c8b6f3d0a9e2b4c7f1a8d5e0c3b6a9f12";

interface VerifyRecord {
  kind: string;
  version: number;
  status: string;
  lockedAt: string | null;
  createdAt: string;
  city: string;
  mediaCount: number;
  approvalCount: number;
  isDemo: boolean;
}

function lookupManifest(hash: string): VerifyRecord | null {
  const cleaned = hash.trim().toLowerCase();
  if (cleaned === DEMO_MANIFEST || cleaned === "demo") {
    return {
      kind: "move_in",
      version: 1,
      status: "sent",
      lockedAt: null,
      createdAt: "2026-03-03T07:42:00Z",
      city: "İstanbul",
      mediaCount: 47,
      approvalCount: 0,
      isDemo: true,
    };
  }
  if (!/^[0-9a-f]{64}$/.test(cleaned)) return null;

  const db = getDb();
  const row = db
    .prepare(
      `SELECT r.id, r.kind, r.version, r.status, r.locked_at, r.created_at, p.city
       FROM reports r
       JOIN properties p ON p.id = r.property_id
       WHERE r.manifest_sha256 = ?
       ORDER BY (r.status = 'locked') DESC, r.created_at ASC LIMIT 1`
    )
    .get(cleaned) as
    | {
        id: string;
        kind: string;
        version: number;
        status: string;
        locked_at: string | null;
        created_at: string;
        city: string | null;
      }
    | undefined;

  if (!row) return null;

  const mediaRow = db
    .prepare(
      `SELECT COUNT(*) AS cnt FROM media m
       JOIN rooms rm ON rm.id = m.room_id
       WHERE rm.report_id = ?`
    )
    .get(row.id) as { cnt: number };

  const appRow = db
    .prepare("SELECT COUNT(*) AS cnt FROM approvals WHERE report_id = ?")
    .get(row.id) as { cnt: number };

  return {
    kind: row.kind,
    version: row.version,
    status: row.status,
    lockedAt: row.locked_at,
    createdAt: row.created_at,
    city: row.city ?? "Türkiye",
    mediaCount: mediaRow?.cnt ?? 0,
    approvalCount: appRow?.cnt ?? 0,
    isDemo: false,
  };
}

function statusLabel(status: string, lockedAt: string | null): string {
  if (status === "locked" && lockedAt) {
    return "İki tarafça onaylandı · Kilitli";
  }
  switch (status) {
    case "disputed":
      return "İtiraz kaydı işlendi";
    case "sent":
      return "Karşı taraf onayı bekleniyor";
    default:
      return "Taslak";
  }
}

export default async function VerifyPage({
  params,
}: {
  params: Promise<{ manifest: string }>;
}) {
  const { manifest } = await params;
  const found = lookupManifest(manifest);

  return (
    <main className="container">
      <p style={{ fontSize: 12.5, fontWeight: 600, color: "var(--muted)", letterSpacing: "0.04em" }}>
        KİRAKANIT · BAĞIMSIZ BÜTÜNLÜK DOĞRULAMA
      </p>
      <h1 style={{ fontSize: 34, marginBottom: 8 }}>Tutanak Parmak İzi Doğrulama</h1>

      {found ? (
        <section className="card">
          <span className={`pill ${found.status === "locked" ? "pill-navy" : "pill-pending"}`}>
            {found.isDemo ? "Örnek Kayıt · Doğrulandı" : "Sunucuda Kayıtlı · Bütünlük Eşleşti"}
          </span>
          <h2 style={{ fontSize: 22, marginTop: 14 }}>
            {found.kind === "move_out" ? "Çıkış Tutanağı" : "Giriş Tutanağı"} · Sürüm {found.version}
          </h2>
          <p style={{ color: "var(--muted)" }}>
            Kişisel verilerin korunması (KVKK) amacıyla bu doğrulama ekranında taraf adları, açık
            adres ve ev içi fotoğraflar gösterilmez; yalnızca parmak izinin sunucu kayıt durumu
            paylaşılır.
          </p>

          <div
            style={{
              display: "grid",
              gridTemplateColumns: "repeat(auto-fit, minmax(180px, 1fr))",
              gap: 12,
              marginTop: 14,
            }}
          >
            <div style={{ background: "var(--bg)", borderRadius: 14, padding: 12 }}>
              <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Durum</div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>{statusLabel(found.status, found.lockedAt)}</div>
            </div>
            <div style={{ background: "var(--bg)", borderRadius: 14, padding: 12 }}>
              <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>İl</div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>{found.city}</div>
            </div>
            <div style={{ background: "var(--bg)", borderRadius: 14, padding: 12 }}>
              <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Sunucu kayıt tarihi</div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>
                {new Date(found.createdAt).toLocaleString("tr-TR")}
              </div>
            </div>
            <div style={{ background: "var(--bg)", borderRadius: 14, padding: 12 }}>
              <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Kayıtlı medya / onay</div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>
                {found.mediaCount} medya · {found.approvalCount} onay
              </div>
            </div>
          </div>

          {found.lockedAt && (
            <p style={{ marginTop: 14, fontSize: 13.5, color: "var(--primary)", fontWeight: 600 }}>
              Kilitlenme zamanı (sunucu): {new Date(found.lockedAt).toLocaleString("tr-TR")}
            </p>
          )}

          <p className="mono" style={{ marginTop: 14, marginBottom: 0, color: "var(--muted)" }}>
            manifest_sha256: {manifest === "demo" ? DEMO_MANIFEST : manifest.toLowerCase()}
          </p>
        </section>
      ) : (
        <section className="card">
          <span className="pill pill-pending">Eşleşme Bulunamadı</span>
          <h2 style={{ fontSize: 22, marginTop: 14 }}>Bu parmak izi sunucuda kayıtlı değil</h2>
          <p style={{ color: "var(--muted)" }}>
            Tutanak yalnızca kullanıcının cihazında (yerel modda) oluşturulmuş ve henüz buluta
            aktarılmamış olabilir ya da QR kod / parmak izi metni hatalıdır.
          </p>
        </section>
      )}

      <div style={{ marginTop: 16 }}>
        <Link className="btn btn-outline" href="/">
          Ana sayfaya dön
        </Link>
      </div>
    </main>
  );
}
