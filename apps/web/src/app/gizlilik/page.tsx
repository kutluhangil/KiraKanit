export default function PrivacyPage() {
  return (
    <main className="container">
      <p style={{ fontSize: 13, fontWeight: 600, color: "var(--muted)" }}>GİZLİLİK VE KVKK</p>
      <h1 style={{ fontSize: 34 }}>KiraKanıt Gizlilik Politikası</h1>

      <section className="card">
        <h2 style={{ fontSize: 20 }}>Yerel öncelikli mimari</h2>
        <p>
          Oda fotoğrafları, hasar notları ve sayaç kayıtları önce yalnızca cihazınızda saklanır.
          Buluta aktarım yalnızca siz yedekleme veya karşı tarafa onay bağlantısı oluşturduğunuzda
          başlar.
        </p>
        <h2 style={{ fontSize: 20 }}>Yurt dışına aktarım (KVKK md. 9)</h2>
        <p>
          Bulut yedekleme ve web onay paylaşımı açıldığında veriler AB (Frankfurt) bölgesindeki
          şifreli ve özel erişimli depolamada (Row Level Security + 15 dakikalık imzalı bağlantılar)
          tutulur.
        </p>
        <h2 style={{ fontSize: 20 }}>Saklama ve kalıcı silme</h2>
        <p>
          Varsayılan saklama süresi çıkış tutanağından 3 yıl sonrasına kadardır. Uygulama içi
          Ayarlar &gt; Hesabı ve kayıtları sil adımıyla veya destek e-postası üzerinden tüm
          verilerinizin 30 gün içinde kalıcı olarak silinmesini talep edebilirsiniz.
        </p>
      </section>
    </main>
  );
}
