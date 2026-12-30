export default function PrivacyPage() {
  return (
    <main className="container">
      <p style={{ fontSize: 13, fontWeight: 600, color: "var(--muted)" }}>GİZLİLİK VE KVKK</p>
      <h1 style={{ fontSize: 34 }}>KiraKanıt Gizlilik Politikası</h1>

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Veri sorumlusu ve iletişim</h2>
        <p>
          <strong>Veri sorumlusu:</strong> Kutluhan Gül (KiraKanıt). Gizlilik, KVKK kapsamındaki
          başvurular ve hesap silme talepleri için herkese açık iletişim adresi:{" "}
          <a href="mailto:destek@kutluhangil.dev" style={{ color: "var(--primary)", fontWeight: 600 }}>
            destek@kutluhangil.dev
          </a>
          .
        </p>

        <h2 style={{ fontSize: 20 }}>Yerel öncelikli mimari</h2>
        <p>
          Oda fotoğrafları, videoları, hasar notları ve sayaç kayıtları önce yalnızca cihazınızda
          saklanır. Buluta aktarım yalnızca siz yedekleme veya karşı tarafa onay bağlantısı
          oluşturduğunuzda başlar. Reklam, takip (ATT) veya üçüncü taraf veri paylaşımı yoktur.
        </p>

        <h2 style={{ fontSize: 20 }}>İşlenen veriler ve yurt dışına aktarım (KVKK md. 9)</h2>
        <p>
          Bulut yedekleme ve web onay paylaşımı açıldığında taraf adları, davet/onay e-postası,
          taşınmaz adresi, oda görselleri, sayaç değerleri ve onay kaydındaki kısmi IP öneki (yalnız
          ilk iki oktet) AB (Frankfurt) bölgesindeki şifreli ve özel erişimli depolamada (Row Level
          Security + 15 dakikalık imzalı bağlantılar) saklanır.
        </p>

        <h2 style={{ fontSize: 20 }}>Saklama süresi ve kalıcı silme</h2>
        <p>
          Varsayılan saklama süresi çıkış tutanağından 3 yıl sonrasına kadardır. Uygulama içinden{" "}
          <strong>Ayarlar &gt; Hesabı ve kayıtları sil</strong> adımıyla cihazdaki ve buluttaki
          kayıtlarınızı doğrudan silebilir ya da{" "}
          <a href="mailto:destek@kutluhangil.dev" style={{ color: "var(--primary)", fontWeight: 600 }}>
            destek@kutluhangil.dev
          </a>{" "}
          adresine e-posta göndererek tüm verilerinizin en geç 30 gün içinde kalıcı olarak
          silinmesini talep edebilirsiniz.
        </p>

        <h2 style={{ fontSize: 20 }}>Hukuki sınır</h2>
        <p style={{ marginBottom: 0 }}>
          KiraKanıt hukuki danışmanlık, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli
          elektronik imza üretmez; delil olarak sunulabilecek tarihli ve SHA-256 parmak izli durum
          kaydı tutar.
        </p>
      </section>
    </main>
  );
}
