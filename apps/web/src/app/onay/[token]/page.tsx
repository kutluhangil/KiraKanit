import { sha256Hex, signMediaUrl } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { ApprovalClient } from "./ApprovalClient";

export const dynamic = "force-dynamic";

interface RemoteApproval {
  decision: "approved" | "disputed";
  note: string | null;
  verified_email: string;
  ip_prefix: string;
  manifest_sha256: string;
  decided_at: string;
}

interface ViewModel {
  propertyLabel: string;
  address: string;
  kindLabel: string;
  date: string;
  manifestSha256: string;
  status: "draft" | "sent" | "approved" | "disputed" | "locked";
  rooms: Array<{
    name: string;
    photos: number;
    media: Array<{ id: string; stepKey: string; sha256: string; signedUrl: string | null }>;
    notes: Array<{ text: string; existedAtMoveIn: boolean }>;
  }>;
  meters: Array<{ kind: string; value: string }>;
  approvals: RemoteApproval[];
}

const METER_META: Record<string, { label: string; unit: string }> = {
  electric: { label: "Elektrik", unit: "kWh" },
  water: { label: "Su", unit: "m³" },
  gas: { label: "Doğalgaz", unit: "m³" },
};

function demoViewModel(): ViewModel {
  return {
    propertyLabel: "Kadıköy daire",
    address: "Caferağa Mah. Moda Cad. No:14/6 Kadıköy, İstanbul",
    kindLabel: "Giriş Tutanağı · Sürüm 1",
    date: "3 Mart 2026",
    manifestSha256: "e8a4f2c90b7d14a51f7c8a2e4390d11c8b6f3d0a9e2b4c7f1a8d5e0c3b6a9f12",
    status: "sent",
    rooms: [
      {
        name: "Salon",
        photos: 14,
        media: [],
        notes: [
          { text: "Pencere yanı parkede yüzeysel çizik", existedAtMoveIn: true },
          { text: "Klima alt duvarında boya lekesi", existedAtMoveIn: true },
        ],
      },
      {
        name: "Mutfak",
        photos: 11,
        media: [],
        notes: [{ text: "Tezgâh sol köşede ince çizik", existedAtMoveIn: true }],
      },
      { name: "Yatak 1", photos: 6, media: [], notes: [] },
      { name: "Yatak 2", photos: 5, media: [], notes: [] },
    ],
    meters: [
      { kind: "Elektrik", value: "14.820 kWh" },
      { kind: "Su", value: "218 m³" },
      { kind: "Doğalgaz", value: "1.402 m³" },
    ],
    approvals: [],
  };
}

function loadLiveReport(token: string): { data?: ViewModel; error?: string } {
  try {
    const db = getDb();
    const tokenHash = sha256Hex(token);
    const invite = db
      .prepare("SELECT report_id, expires_at FROM report_invites WHERE token_hash = ?")
      .get(tokenHash) as { report_id: string; expires_at: string } | undefined;

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return { error: "Davet bağlantısı geçersiz veya süresi dolmuş." };
    }

    const report = db
      .prepare(
        `SELECT r.id, r.kind, r.version, r.status, r.manifest_sha256, r.created_at,
                p.label, p.address_text, p.city, p.floor_unit
         FROM reports r
         JOIN properties p ON p.id = r.property_id
         WHERE r.id = ?`
      )
      .get(invite.report_id) as
      | {
          id: string;
          kind: string;
          version: number;
          status: ViewModel["status"];
          manifest_sha256: string | null;
          created_at: string;
          label: string;
          address_text: string | null;
          city: string | null;
          floor_unit: string | null;
        }
      | undefined;

    if (!report) {
      return { error: "Tutanak kaydı bulunamadı." };
    }

    const rooms = db
      .prepare("SELECT id, name, sort FROM rooms WHERE report_id = ? ORDER BY sort ASC")
      .all(report.id) as Array<{ id: string; name: string; sort: number }>;

    const mediaStmt = db.prepare(
      "SELECT id, step_key, sha256 FROM media WHERE room_id = ? ORDER BY captured_at_device ASC"
    );
    const damageStmt = db.prepare(
      "SELECT note, severity, existed_at_move_in FROM damages WHERE media_id = ?"
    );

    const mappedRooms = rooms.map((rm) => {
      const mediaRows = mediaStmt.all(rm.id) as Array<{ id: string; step_key: string; sha256: string }>;
      const notes: Array<{ text: string; existedAtMoveIn: boolean }> = [];
      for (const m of mediaRows) {
        const dmgRows = damageStmt.all(m.id) as Array<{
          note: string | null;
          severity: string;
          existed_at_move_in: number;
        }>;
        for (const d of dmgRows) {
          notes.push({
            text: d.note && d.note.trim().length > 0 ? d.note : d.severity,
            existedAtMoveIn: Boolean(d.existed_at_move_in),
          });
        }
      }
      return {
        name: rm.name,
        photos: mediaRows.length,
        media: mediaRows.map((m) => ({
          id: m.id,
          stepKey: m.step_key,
          sha256: m.sha256,
          signedUrl: signMediaUrl(m.id, 900),
        })),
        notes,
      };
    });

    const meterRows = db
      .prepare("SELECT kind, value FROM meters WHERE report_id = ?")
      .all(report.id) as Array<{ kind: string; value: string | null }>;

    const approvalRows = db
      .prepare(
        `SELECT decision, note, verified_email, ip_prefix, manifest_sha256, decided_at
         FROM approvals WHERE report_id = ? ORDER BY decided_at ASC`
      )
      .all(report.id) as unknown as RemoteApproval[];

    const kindText = report.kind === "move_out" ? "Çıkış Tutanağı" : "Giriş Tutanağı";
    return {
      data: {
        propertyLabel: report.label,
        address: [report.address_text, report.floor_unit, report.city].filter(Boolean).join(" · "),
        kindLabel: `${kindText} · Sürüm ${report.version}`,
        date: new Date(report.created_at).toLocaleDateString("tr-TR"),
        manifestSha256: report.manifest_sha256 ?? "",
        status: report.status,
        rooms: mappedRooms,
        meters: meterRows
          .filter((m) => Boolean(m.value && m.value.trim().length > 0))
          .map((m) => {
            const meta = METER_META[m.kind] ?? { label: m.kind, unit: "" };
            return {
              kind: meta.label,
              value: meta.unit ? `${m.value} ${meta.unit}` : String(m.value),
            };
          }),
        approvals: approvalRows,
      },
    };
  } catch {
    return { error: "Tutanak bilgisi okunurken sunucu hatası oluştu." };
  }
}

export default async function ApprovalPage({
  params,
}: {
  params: Promise<{ token: string }>;
}) {
  const { token } = await params;
  const isDemo = token === "demo";

  const result = isDemo ? { data: demoViewModel() } : loadLiveReport(token);
  const report = result.data;

  if (!report) {
    return (
      <main className="container">
        <p style={{ fontSize: 12.5, fontWeight: 600, color: "var(--muted)" }}>KİRAKANIT</p>
        <section className="card">
          <h1 style={{ fontSize: 28 }}>Tutanak açılamadı</h1>
          <p style={{ color: "var(--muted)" }}>{result.error ?? "Geçersiz davet bağlantısı."}</p>
        </section>
      </main>
    );
  }

  return (
    <main className="container">
      <p style={{ fontSize: 12.5, fontWeight: 600, color: "var(--muted)", letterSpacing: "0.04em" }}>
        KİRAKANIT · SALT OKUNUR TUTANAK GÖRÜNÜMÜ
      </p>
      <h1 style={{ fontSize: 34, marginBottom: 4 }}>{report.propertyLabel}</h1>
      <p style={{ color: "var(--muted)", marginTop: 0 }}>
        {report.kindLabel} · {report.date} · {report.address}
      </p>

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Odalar ve hasar notları</h2>
        {report.rooms.map((room) => (
          <div
            key={room.name}
            style={{
              padding: "14px 0",
              borderBottom: "1px solid var(--divider)",
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", fontWeight: 600 }}>
              <span>{room.name}</span>
              <span style={{ color: "var(--muted)", fontSize: 14 }}>{room.photos} fotoğraf</span>
            </div>

            {room.media.length > 0 && (
              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(auto-fill, minmax(140px, 1fr))",
                  gap: 10,
                  marginTop: 10,
                }}
              >
                {room.media.map((m) => (
                  <figure key={m.id} style={{ margin: 0 }}>
                    {m.signedUrl ? (
                      <img
                        src={m.signedUrl}
                        alt={`${room.name} - ${m.stepKey}`}
                        style={{
                          width: "100%",
                          aspectRatio: "4 / 3",
                          objectFit: "cover",
                          borderRadius: 12,
                          background: "var(--surface-subtle)",
                        }}
                      />
                    ) : (
                      <div
                        style={{
                          width: "100%",
                          aspectRatio: "4 / 3",
                          borderRadius: 12,
                          background: "var(--surface-subtle)",
                        }}
                      />
                    )}
                    <figcaption className="mono" style={{ color: "var(--muted)", fontSize: 11, marginTop: 4 }}>
                      {m.stepKey} · #{m.sha256.slice(0, 10)}
                    </figcaption>
                  </figure>
                ))}
              </div>
            )}

            {room.notes.map((n, idx) => (
              <p
                key={`${n.text}-${idx}`}
                style={{ margin: "6px 0 0", fontSize: 13.5, color: "var(--pending-text)" }}
              >
                • {n.text} {n.existedAtMoveIn ? "(Girişte vardı)" : ""}
              </p>
            ))}
          </div>
        ))}
      </section>

      {report.meters.length > 0 && (
        <section className="card">
          <h2 style={{ fontSize: 20 }}>Sayaç endeksleri</h2>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(160px, 1fr))", gap: 12 }}>
            {report.meters.map((m) => (
              <div
                key={m.kind}
                style={{
                  background: "var(--bg)",
                  borderRadius: 14,
                  padding: 12,
                }}
              >
                <div style={{ fontSize: 12.5, color: "var(--muted)", fontWeight: 600 }}>{m.kind}</div>
                <div style={{ fontSize: 17, fontWeight: 700 }}>{m.value}</div>
              </div>
            ))}
          </div>
        </section>
      )}

      {report.approvals.length > 0 && (
        <section className="card">
          <h2 style={{ fontSize: 20 }}>Kayıtlı onaylar</h2>
          {report.approvals.map((a, idx) => (
            <div key={idx} style={{ padding: "8px 0", borderBottom: "1px solid var(--divider)" }}>
              <strong>{a.decision === "approved" ? "Onaylandı" : "İtiraz var"}</strong> · {a.verified_email} · IP{" "}
              {a.ip_prefix}
              {a.note && <p style={{ margin: "4px 0 0", color: "var(--pending-text)" }}>{a.note}</p>}
            </div>
          ))}
        </section>
      )}

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Bütünlük parmak izi</h2>
        <p className="mono" style={{ color: "var(--muted)", margin: 0 }}>
          manifest_sha256: {report.manifestSha256}
        </p>
        <p style={{ fontSize: 13, color: "var(--muted)", marginBottom: 0 }}>
          Her fotoğrafın SHA-256 parmak izi ve sunucu alış zaman kaydı bu özete bağlıdır; sonradan
          tek bir piksel değişse doğrulama tutmaz.
        </p>
      </section>

      <ApprovalClient
        token={token}
        initialStatus={report.status}
        manifestSha256={report.manifestSha256}
        isDemo={isDemo}
      />

      <p style={{ fontSize: 12.5, color: "var(--muted)" }}>
        Önemli hukuki sınır: Bu kayıt bir hukuki görüş, noter tasdiki veya 5070 sayılı Kanun
        kapsamında nitelikli elektronik imza/zaman damgası değildir; HMK md. 199 kapsamında takdiri
        delil olarak değerlendirilebilecek, bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli
        durum kaydıdır.
      </p>
    </main>
  );
}
