import { ApprovalClient } from "./ApprovalClient";

export default async function ApprovalPage({
  params,
}: {
  params: Promise<{ token: string }>;
}) {
  const { token } = await params;
  const isDemo = token === "demo";

  const report = {
    propertyLabel: "Kadıköy daire",
    address: "Caferağa Mah. Moda Cad. No:14/6 Kadıköy, İstanbul",
    kindLabel: "Giriş Tutanağı · Sürüm 1",
    date: "3 Mart 2026",
    manifestSha256: "e8a4f2c90b7d14a51f7c8a2e4390d11c8b6f3d0a9e2b4c7f1a8d5e0c3b6a9f12",
    status: "sent" as const,
    rooms: [
      { name: "Salon", photos: 14, notes: ["Pencere yanı parkede yüzeysel çizik", "Klima alt duvarında boya lekesi"] },
      { name: "Mutfak", photos: 11, notes: ["Tezgâh sol köşede ince çizik"] },
      { name: "Yatak 1", photos: 6, notes: [] },
      { name: "Yatak 2", photos: 5, notes: [] },
    ],
    meters: [
      { kind: "Elektrik", value: "14.820 kWh" },
      { kind: "Su", value: "218 m³" },
      { kind: "Doğalgaz", value: "1.402 m³" },
    ],
  };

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
              padding: "12px 0",
              borderBottom: "1px solid var(--divider)",
            }}
          >
            <div style={{ display: "flex", justifyContent: "space-between", fontWeight: 600 }}>
              <span>{room.name}</span>
              <span style={{ color: "var(--muted)", fontSize: 14 }}>{room.photos} fotoğraf</span>
            </div>
            {room.notes.map((n) => (
              <p key={n} style={{ margin: "4px 0 0", fontSize: 13.5, color: "var(--pending-text)" }}>
                • {n}
              </p>
            ))}
          </div>
        ))}
      </section>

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

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Bütünlük parmak izi</h2>
        <p className="mono" style={{ color: "var(--muted)", margin: 0 }}>
          manifest_sha256: {report.manifestSha256}
        </p>
        <p style={{ fontSize: 13, color: "var(--muted)", marginBottom: 0 }}>
          Her fotoğrafın parmak izi ve sunucu alış zamanı bu özete bağlıdır; sonradan tek bir
          piksel değişse doğrulama tutmaz.
        </p>
      </section>

      <ApprovalClient
        token={token}
        initialStatus={report.status}
        manifestSha256={report.manifestSha256}
        isDemo={isDemo}
      />

      <p style={{ fontSize: 12.5, color: "var(--muted)" }}>
        Bu kayıt bir hukuki görüş, noter tasdiki veya e-imza değildir; tarihli ve değiştirilemez
        durum kaydıdır.
      </p>
    </main>
  );
}
