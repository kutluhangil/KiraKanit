import Link from "next/link";

export default function HomePage() {
  return (
    <main className="container">
      <p style={{ fontSize: 13, fontWeight: 600, color: "var(--muted)", letterSpacing: "0.04em" }}>
        ÇİFT ONAYLI KİRA TESLİM TUTANAĞI
      </p>
      <h1 style={{ fontSize: 40, marginBottom: 12 }}>KiraKanıt</h1>
      <p style={{ fontSize: 17, color: "var(--muted)", maxWidth: 620 }}>
        Eve girerken ve çıkarken taşınmazın durumunu oda oda kaydet, iki taraf kendi telefonundan
        veya web üzerinden onaylasın; depozito konuşmasında elinde SHA-256 parmak iziyle bütünlüğü
        doğrulanabilen tarihli durum kaydı olsun.
      </p>

      <div className="card" style={{ marginTop: 24 }}>
        <h2 style={{ fontSize: 22 }}>Karşı taraf onay görünümü</h2>
        <p style={{ color: "var(--muted)" }}>
          Size gönderilen davet bağlantısını açarak uygulama indirmeden tüm oda fotoğraflarını, hasar
          notlarını, sayaç endekslerini ve SHA-256 parmak izi özetini inceleyebilir; tek kullanımlık
          e-posta koduyla onaylayabilir veya itiraz notu düşebilirsiniz.
        </p>
        <div style={{ display: "flex", gap: 12, flexWrap: "wrap", marginTop: 16 }}>
          <Link className="btn btn-primary" href="/onay/demo">
            Örnek tutanağı incele
          </Link>
          <Link className="btn btn-outline" href="/gizlilik">
            Gizlilik ve KVKK
          </Link>
        </div>
      </div>

      <p style={{ fontSize: 13, color: "var(--muted)" }}>
        Önemli hukuki sınır: KiraKanıt hukuki görüş, noter tasdiki veya 5070 sayılı Kanun kapsamında
        nitelikli elektronik imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak
        değerlendirilebilecek, bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli durum kaydı
        tutar.
      </p>
    </main>
  );
}
