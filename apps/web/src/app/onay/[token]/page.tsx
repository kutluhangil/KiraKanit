import { sha256Hex, signMediaUrl } from "@/lib/crypto";
import { getDb } from "@/lib/db";
import { ApprovalClient } from "./ApprovalClient";

export const dynamic = "force-dynamic";

interface DamageOverlay {
  centerX: number;
  centerY: number;
  radius: number;
  note: string;
  existedAtMoveIn: boolean;
}

interface RemoteApproval {
  decision: "approved" | "disputed";
  note: string | null;
  verified_email: string;
  ip_prefix: string;
  manifest_sha256: string;
  decided_at: string;
}

interface TrDetails {
  apartmentType?: string;
  furnished?: boolean;
  paintCondition?: string;
  paintNote?: string;
  keys?: {
    doorKeys?: number;
    lockChanged?: boolean;
    buildingTags?: number;
    garageRemotes?: number;
    mailboxKeys?: number;
    siteCards?: number;
  };
  deposit?: {
    amount?: string;
    currency?: string;
    paymentMethod?: string;
    refundNote?: string;
  };
  duesCleared?: boolean;
  duesNote?: string;
  systems?: {
    combiStatus?: string;
    dampnessStatus?: string;
    windowsStatus?: string;
    plumbingStatus?: string;
  };
  handover?: {
    keysReturnedAt?: string;
    receivedBy?: string;
    tbk335Statement?: string;
  };
}

interface ViewModel {
  propertyLabel: string;
  address: string;
  kindLabel: string;
  date: string;
  manifestSha256: string;
  status: "draft" | "sent" | "approved" | "disputed" | "locked";
  trDetails: TrDetails;
  rooms: Array<{
    id: string;
    name: string;
    photos: number;
    media: Array<{
      id: string;
      kind: string;
      stepKey: string;
      sha256: string;
      signedUrl: string | null;
      damages: DamageOverlay[];
    }>;
    notes: Array<{ text: string; existedAtMoveIn: boolean }>;
  }>;
  meters: Array<{ id: string; kind: string; value: string; subscriberNo?: string }>;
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
    trDetails: {
      apartmentType: "2+1",
      furnished: false,
      paintCondition: "Yeni boyalı",
      keys: { doorKeys: 3, buildingTags: 2, garageRemotes: 1, mailboxKeys: 1 },
      deposit: { amount: "40.000", currency: "TL", paymentMethod: "IBAN / Havale" },
      duesCleared: true,
      systems: {
        combiStatus: "Çalışıyor",
        dampnessStatus: "Rutubet yok",
        windowsStatus: "Sağlam",
        plumbingStatus: "Kaçak yok",
      },
    },
    rooms: [
      {
        id: "demo-salon",
        name: "Salon",
        photos: 14,
        media: [],
        notes: [
          { text: "Pencere yanı parkede yüzeysel çizik", existedAtMoveIn: true },
          { text: "Klima alt duvarında boya lekesi", existedAtMoveIn: true },
        ],
      },
      {
        id: "demo-mutfak",
        name: "Mutfak",
        photos: 11,
        media: [],
        notes: [{ text: "Tezgâh sol köşede ince çizik", existedAtMoveIn: true }],
      },
      { id: "demo-y1", name: "Yatak 1", photos: 6, media: [], notes: [] },
      { id: "demo-y2", name: "Yatak 2", photos: 5, media: [], notes: [] },
    ],
    meters: [
      { id: "demo-e", kind: "Elektrik", value: "14.820 kWh", subscriberNo: "CK-4019283" },
      { id: "demo-w", kind: "Su", value: "218 m³", subscriberNo: "ISKI-881204" },
      { id: "demo-g", kind: "Doğalgaz", value: "1.402 m³", subscriberNo: "IGDAS-552019" },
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
        `SELECT r.id, r.kind, r.version, r.status, r.manifest_sha256, r.tr_details_json, r.created_at,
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
          tr_details_json: string | null;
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

    let trDetails: TrDetails = {};
    try {
      trDetails = JSON.parse(report.tr_details_json || "{}") as TrDetails;
    } catch {
      trDetails = {};
    }

    const rooms = db
      .prepare("SELECT id, name, sort FROM rooms WHERE report_id = ? ORDER BY sort ASC")
      .all(report.id) as Array<{ id: string; name: string; sort: number }>;

    const mediaStmt = db.prepare(
      "SELECT id, kind, step_key, sha256 FROM media WHERE room_id = ? ORDER BY captured_at_device ASC"
    );
    const damageStmt = db.prepare(
      "SELECT shape_json, note, severity, existed_at_move_in FROM damages WHERE media_id = ?"
    );

    const clamp01 = (v: unknown, fb: number) => {
      const n = Number(v);
      return Number.isFinite(n) ? Math.max(0, Math.min(1, n)) : fb;
    };

    const mappedRooms = rooms.map((rm) => {
      const mediaRows = mediaStmt.all(rm.id) as Array<{ id: string; kind: string; step_key: string; sha256: string }>;
      const notes: Array<{ text: string; existedAtMoveIn: boolean }> = [];
      const mappedMedia = mediaRows.map((m) => {
        const dmgRows = damageStmt.all(m.id) as Array<{
          shape_json: string;
          note: string | null;
          severity: string;
          existed_at_move_in: number;
        }>;
        const overlays: DamageOverlay[] = [];
        for (const d of dmgRows) {
          const text = d.note && d.note.trim().length > 0 ? d.note : d.severity;
          notes.push({ text, existedAtMoveIn: Boolean(d.existed_at_move_in) });
          try {
            const shape = JSON.parse(d.shape_json) as {
              centerX?: number;
              centerY?: number;
              radius?: number;
            };
            overlays.push({
              centerX: clamp01(shape.centerX, 0.5),
              centerY: clamp01(shape.centerY, 0.5),
              radius: Math.max(0.03, Math.min(0.45, clamp01(shape.radius, 0.14))),
              note: text,
              existedAtMoveIn: Boolean(d.existed_at_move_in),
            });
          } catch {
            // ignore malformed shape
          }
        }
        return {
          id: m.id,
          kind: m.kind,
          stepKey: m.step_key,
          sha256: m.sha256,
          signedUrl: signMediaUrl(m.id, 900),
          damages: overlays,
        };
      });

      return {
        id: rm.id,
        name: rm.name,
        photos: mediaRows.length,
        media: mappedMedia,
        notes,
      };
    });

    const meterRows = db
      .prepare("SELECT id, kind, value, subscriber_no FROM meters WHERE report_id = ?")
      .all(report.id) as Array<{ id: string; kind: string; value: string | null; subscriber_no: string | null }>;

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
        trDetails,
        rooms: mappedRooms,
        meters: meterRows
          .filter((m) => Boolean((m.value && m.value.trim().length > 0) || (m.subscriber_no && m.subscriber_no.trim().length > 0)))
          .map((m) => {
            const meta = METER_META[m.kind] ?? { label: m.kind, unit: "" };
            return {
              id: m.id,
              kind: meta.label,
              value: m.value && m.value.trim().length > 0 ? (meta.unit ? `${m.value} ${meta.unit}` : m.value) : "Girilmedi",
              subscriberNo: m.subscriber_no?.trim() || undefined,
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

  const tr = report.trDetails;
  const hasTrSummary = Boolean(tr.paintCondition || tr.keys || tr.deposit?.amount || tr.systems || tr.handover?.tbk335Statement);

  return (
    <main className="container">
      <p style={{ fontSize: 12.5, fontWeight: 600, color: "var(--muted)", letterSpacing: "0.04em" }}>
        KİRAKANIT · SALT OKUNUR TUTANAK GÖRÜNÜMÜ
      </p>
      <h1 style={{ fontSize: 34, marginBottom: 4 }}>{report.propertyLabel}</h1>
      <p style={{ color: "var(--muted)", marginTop: 0 }}>
        {report.kindLabel} · {report.date} · {report.address}
      </p>

      {hasTrSummary && (
        <section className="card">
          <h2 style={{ fontSize: 20 }}>Teslim, Boya, Anahtar ve Depozito Özeti</h2>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))", gap: 10 }}>
            {tr.paintCondition && (
              <div style={{ background: "var(--bg)", borderRadius: 12, padding: 12 }}>
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Boya / Daire Tipi</div>
                <div style={{ fontSize: 14.5, fontWeight: 700 }}>
                  {tr.paintCondition}
                  {tr.apartmentType ? ` · ${tr.apartmentType}` : ""}
                  {tr.furnished !== undefined ? (tr.furnished ? " · Eşyalı" : " · Boş") : ""}
                </div>
              </div>
            )}
            {tr.keys && (
              <div style={{ background: "var(--bg)", borderRadius: 12, padding: 12 }}>
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Anahtar / Kart / Kumanda</div>
                <div style={{ fontSize: 14, fontWeight: 600 }}>
                  Kapı: {tr.keys.doorKeys ?? 0} · Tag: {tr.keys.buildingTags ?? 0} · Kumanda:{" "}
                  {tr.keys.garageRemotes ?? 0} · Posta: {tr.keys.mailboxKeys ?? 0}
                  {tr.keys.siteCards ? ` · Site kartı: ${tr.keys.siteCards}` : ""}
                  {tr.keys.lockChanged ? " · Kilit değişti" : ""}
                </div>
              </div>
            )}
            {tr.deposit?.amount && (
              <div style={{ background: "var(--bg)", borderRadius: 12, padding: 12 }}>
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Depozito (Güvence Bedeli)</div>
                <div style={{ fontSize: 14.5, fontWeight: 700 }}>
                  {tr.deposit.amount} {tr.deposit.currency ?? "TL"} · {tr.deposit.paymentMethod ?? ""}
                </div>
                {tr.deposit.refundNote && (
                  <div style={{ fontSize: 12.5, color: "var(--muted)", marginTop: 4 }}>{tr.deposit.refundNote}</div>
                )}
              </div>
            )}
            {(tr.duesCleared !== undefined || tr.duesNote) && (
              <div style={{ background: "var(--bg)", borderRadius: 12, padding: 12 }}>
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Aidat ve Fatura Devri</div>
                <div style={{ fontSize: 13.5, fontWeight: 600 }}>
                  {tr.duesCleared ? "Borçsuz devredildi" : "Devir notu mevcut"}
                  {tr.duesNote ? ` · ${tr.duesNote}` : ""}
                </div>
              </div>
            )}
            {tr.systems && (
              <div style={{ background: "var(--bg)", borderRadius: 12, padding: 12 }}>
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 600 }}>Kombi / Rutubet / Tesisat</div>
                <div style={{ fontSize: 13.5, fontWeight: 600 }}>
                  {[tr.systems.combiStatus, tr.systems.dampnessStatus, tr.systems.windowsStatus, tr.systems.plumbingStatus]
                    .filter(Boolean)
                    .join(" · ")}
                </div>
              </div>
            )}
          </div>
          {tr.paintNote && (
            <p style={{ marginTop: 10, marginBottom: 0, fontSize: 13, color: "var(--muted)" }}>
              Boya notu: {tr.paintNote}
            </p>
          )}
          {(tr.handover?.keysReturnedAt || tr.handover?.receivedBy) && (
            <p style={{ marginTop: 8, marginBottom: 0, fontSize: 13, color: "var(--muted)" }}>
              Anahtar teslimi: {[tr.handover.keysReturnedAt, tr.handover.receivedBy].filter(Boolean).join(" · ")}
            </p>
          )}
          {tr.handover?.tbk335Statement && (
            <p style={{ marginTop: 12, marginBottom: 0, fontSize: 13.5, color: "var(--primary)", fontWeight: 600 }}>
              Anahtar Teslim &amp; TBK md. 335 Şerhi: {tr.handover.tbk335Statement}
            </p>
          )}
        </section>
      )}

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Odalar ve hasar notları</h2>
        {report.rooms.map((room) => (
          <div
            key={room.id}
            style={{
              padding: "14px 0",
              borderBottom: "1px solid var(--divider)",
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", fontWeight: 600 }}>
              <span>{room.name}</span>
              <span style={{ color: "var(--muted)", fontSize: 14 }}>{room.photos} medya</span>
            </div>

            {room.media.length > 0 && (
              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(auto-fill, minmax(180px, 1fr))",
                  gap: 12,
                  marginTop: 10,
                }}
              >
                {room.media.map((m) => (
                  <figure key={m.id} style={{ margin: 0 }}>
                    <div
                      style={{
                        position: "relative",
                        width: "100%",
                        aspectRatio: "4 / 3",
                        borderRadius: 12,
                        overflow: "hidden",
                        background: "var(--surface-subtle)",
                      }}
                    >
                      {m.signedUrl &&
                        (m.kind === "video" ? (
                          <video
                            src={m.signedUrl}
                            controls
                            playsInline
                            preload="metadata"
                            style={{
                              width: "100%",
                              height: "100%",
                              objectFit: "cover",
                              display: "block",
                            }}
                          />
                        ) : (
                          <img
                            src={m.signedUrl}
                            alt={`${room.name} - ${m.stepKey}`}
                            style={{
                              width: "100%",
                              height: "100%",
                              objectFit: "cover",
                              display: "block",
                            }}
                          />
                        ))}
                      {m.damages.length > 0 && (
                        <svg
                          viewBox="0 0 100 75"
                          preserveAspectRatio="none"
                          style={{
                            position: "absolute",
                            inset: 0,
                            width: "100%",
                            height: "100%",
                            pointerEvents: "none",
                          }}
                        >
                          {m.damages.map((d, dIdx) => (
                            <circle
                              key={dIdx}
                              cx={d.centerX * 100}
                              cy={d.centerY * 75}
                              r={d.radius * 75}
                              fill="rgba(196, 106, 0, 0.20)"
                              stroke="#c46a00"
                              strokeWidth="2.2"
                            />
                          ))}
                        </svg>
                      )}
                    </div>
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
          <h2 style={{ fontSize: 20 }}>Sayaç endeksleri ve tesisat numaraları</h2>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(170px, 1fr))", gap: 12 }}>
            {report.meters.map((m) => (
              <div
                key={m.id}
                style={{
                  background: "var(--bg)",
                  borderRadius: 14,
                  padding: 12,
                }}
              >
                <div style={{ fontSize: 12.5, color: "var(--muted)", fontWeight: 600 }}>{m.kind}</div>
                <div style={{ fontSize: 17, fontWeight: 700 }}>{m.value}</div>
                {m.subscriberNo && (
                  <div className="mono" style={{ fontSize: 11.5, color: "var(--muted)", marginTop: 2 }}>
                    Tesisat: {m.subscriberNo}
                  </div>
                )}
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
          Her fotoğrafın SHA-256 parmak izi ve sunucu alış zaman kaydı bu özete bağlıdır. Bağımsız
          doğrulama:{" "}
          <a
            href={`/dogrula/${isDemo ? "demo" : report.manifestSha256}`}
            style={{ color: "var(--primary)", fontWeight: 600 }}
          >
            kirakanit.kutluhangil.dev/dogrula
          </a>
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
