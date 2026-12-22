# Mağaza Gizlilik Etiketleri (App Store Privacy Nutrition Label & Google Play Data Safety)

## Özet
- **Reklam / Takip (ATT):** Yok. Hiçbir veri reklam ağlarıyla veya veri aracılarıyla paylaşılmaz.
- **Yerel öncelikli:** Fotoğraflar, hasar notları ve sayaç kayıtları kullanıcı yedekleme veya paylaşım başlatana kadar yalnızca cihazda saklanır.
- **Bulut bölgesi:** AB (Frankfurt), aktarım sırasında TLS 1.3 ve depolamada şifreli özel bucket (RLS + 15 dk imzalı URL).

## Toplanan Veri Kategorileri (Yalnız bulut yedekleme / onay paylaşımı açıldığında)

| Kategori | Amaç | Kimlikle Bağlı mı? | Takip İçin mi? |
|---|---|---|---|
| İletişim Bilgileri (Ad, E-posta) | Taraf tanımı ve tek kullanımlık onay kodu | Evet | Hayır |
| Kullanıcı İçeriği (Oda fotoğrafları/videoları, hasar notları, sayaç değerleri) | Tutanak oluşturma ve karşı taraf onayı | Evet | Hayır |
| Yaklaşık Konum (Yalnız il/ilçe, isteğe bağlı) | PDF kapak bilgisi | Hayır | Hayır |
| Tanılama / Kısmi IP (Yalnız ilk iki oktet) | Onay kaydı bütünlüğü | Hayır | Hayır |

## Hesap ve Veri Silme (App Store 5.1.1(v) & Google Play)
- Uygulama içi: **Ayarlar > Hesabı ve yerel kayıtları sil**.
- Web: `https://kirakanit.kutluhangil.dev/gizlilik`
- Bulut kayıtları silme talebinden itibaren en geç 30 gün içinde kalıcı olarak silinir.
