# Mağaza Gizlilik Etiketleri (App Store Privacy Nutrition Label & Google Play Data Safety)

## Özet
- **Reklam / Takip (ATT):** Yok. Hiçbir veri reklam ağlarıyla veya veri aracılarıyla paylaşılmaz.
- **Yerel öncelikli:** Fotoğraflar, hasar notları ve sayaç kayıtları kullanıcı yedekleme veya karşı taraf onayı başlatana kadar yalnızca cihazda saklanır.
- **Sunucu ve Depolama:** Türkiye'de barındırılan özel KiraKanıt sunucusu (`kirakanit.kutluhangil.dev`, TLS 1.3 / Cloudflare Tunnel, erişim kontrollü depolama ve 15 dakikalık HMAC imzalı medya bağlantıları).

## Toplanan Veri Kategorileri (Yalnız bulut yedekleme / onay paylaşımı açıldığında)

| Kategori | Amaç | Kimlikle Bağlı mı? | Takip İçin mi? |
|---|---|---|---|
| İletişim Bilgileri (Ad, E-posta) | Taraf tanımı ve tek kullanımlık onay kodu | Evet | Hayır |
| Kullanıcı İçeriği (Oda fotoğrafları/videoları, hasar notları, sayaç değerleri) | Tutanak oluşturma ve karşı taraf onayı | Evet | Hayır |
| Yaklaşık Konum (Yalnız il/ilçe, isteğe bağlı) | PDF kapak bilgisi | Hayır | Hayır |
| Tanılama / Kısmi IP (Yalnız ilk iki oktet) | Onay kaydı bütünlüğü | Hayır | Hayır |

## Hesap ve Veri Silme (App Store 5.1.1(v) & Google Play)
- Uygulama içi: **Ayarlar > Hesabı ve yerel kayıtları sil** (cihaz ve sunucu kayıtlarını siler).
- Web ve iletişim: `https://kirakanit.kutluhangil.dev/gizlilik` · `destek@kutluhangil.dev`
- Silme talepleri en geç 30 gün içinde kalıcı olarak tamamlanır.
