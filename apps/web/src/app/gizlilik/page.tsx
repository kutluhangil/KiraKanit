export default function PrivacyPage() {
  return (
    <main className="container">
      <p style={{ fontSize: 13, fontWeight: 600, color: "var(--muted)" }}>
        GİZLİLİK VE KVKK AYDINLATMA METNİ (6698 SAYILI KANUN MD. 10 &amp; 11)
      </p>
      <h1 style={{ fontSize: 34 }}>KiraKanıt Gizlilik Politikası</h1>

      <section className="card">
        <h2 style={{ fontSize: 20 }}>1. Veri sorumlusu ve iletişim</h2>
        <p>
          <strong>Veri sorumlusu:</strong> Kutluhan Gül (KiraKanıt). Gizlilik, KVKK md. 11
          kapsamındaki bilgi/düzeltme/silme başvuruları ve destek için iletişim adresi:{" "}
          <a href="mailto:destek@kutluhangil.dev" style={{ color: "var(--primary)", fontWeight: 600 }}>
            destek@kutluhangil.dev
          </a>
          .
        </p>

        <h2 style={{ fontSize: 20 }}>2. Yerel öncelikli mimari ve Türkiye&apos;de barındırma</h2>
        <p>
          Oda fotoğrafları, videoları, hasar notları ve sayaç kayıtları varsayılan olarak yalnızca
          kullanıcının cihazında saklanır. Bulut yedekleme veya karşı taraf onay bağlantısı
          oluşturulduğunda veritabanı ve medya dosyaları <strong>Türkiye&apos;de barındırılan</strong>{" "}
          KiraKanıt sunucusunda erişim kontrollü olarak ve 15 dakikalık imzalı bağlantılarla tutulur.
          Reklam, kullanıcı takibi (ATT) veya veri aracısı paylaşımı yoktur.
        </p>

        <h2 style={{ fontSize: 20 }}>3. İşlenen veriler ve hukuki sebepler (KVKK md. 5/2)</h2>
        <p>
          Hesap e-postası, taraf adları, taşınmaz adresi, oda görselleri, sayaç değerleri ve onay
          kaydındaki kısmi IP öneki (yalnız ilk iki oktet) yalnızca tutanak hizmetinin sunulması (
          <strong>KVKK md. 5/2(c)</strong> sözleşmenin ifası) ve tarafların teslim/tahliye anındaki
          haklarının belgelenmesi (<strong>KVKK md. 5/2(e)</strong> bir hakkın tesisi/korunması)
          amaçlarıyla işlenir. Ağ güvenliği için Cloudflare şifreli tünel katmanı kullanılır (kalıcı
          depolama yapılmaz). Tek kullanımlık doğrulama kodu e-postalarının iletiminde yalnızca
          alıcı e-posta adresi ve 6 haneli kod e-posta iletim servisinden geçer; fotoğraf veya adres
          bilgisi e-posta sağlayıcısına gönderilmez.
        </p>

        <h2 style={{ fontSize: 20 }}>4. Saklama süresi, kalıcı silme ve KVKK md. 11 hakları</h2>
        <p>
          Varsayılan saklama süresi çıkış tutanağından 3 yıl sonrasına kadardır. Uygulama içinden{" "}
          <strong>Ayarlar &gt; Hesabı ve yerel kayıtları sil</strong> adımıyla cihazdaki ve
          sunucudaki kayıtlarınızı anında silebilir ya da{" "}
          <a href="mailto:destek@kutluhangil.dev" style={{ color: "var(--primary)", fontWeight: 600 }}>
            destek@kutluhangil.dev
          </a>{" "}
          adresine yazarak KVKK md. 11 kapsamındaki tüm haklarınızı kullanabilirsiniz (başvurular
          en geç 30 gün içinde sonuçlandırılır).
        </p>

        <h2 style={{ fontSize: 20 }}>5. Hukuki sınır</h2>
        <p style={{ marginBottom: 0 }}>
          KiraKanıt hukuki danışmanlık, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli
          elektronik imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak
          değerlendirilebilecek, bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli durum kaydı
          tutar.
        </p>
      </section>
    </main>
  );
}
