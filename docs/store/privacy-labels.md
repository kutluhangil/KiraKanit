# Mağaza Gizlilik Etiketleri (App Store Privacy Nutrition Label & Google Play Data Safety)

## Özet
- **Reklam / Takip (ATT):** Yok (`NSPrivacyTracking = false`). Hiçbir veri reklam ağlarıyla veya veri aracılarıyla paylaşılmaz.
- **Yerel öncelikli:** Fotoğraflar, hasar notları ve sayaç kayıtları kullanıcı bulut yedekleme veya karşı taraf onayı başlatana kadar yalnızca cihazda saklanır.
- **Sunucu ve Alt İşleyiciler:**
  - Ana arka uç ve depolama: Türkiye'de barındırılan özel KiraKanıt sunucusu (`kirakanit.kutluhangil.dev`, TLS 1.3 / Cloudflare Tunnel, SQLite WAL + 15 dakikalık HMAC imzalı özel medya erişimi).
  - E-posta iletimi (yalnız tek kullanımlık 6 haneli giriş/onay kodu için): Resend API (`kutluhangil.dev` alan adından).

## Toplanan Veri Kategorileri (Yalnız bulut hesabı / onay paylaşımı açıldığında)

| Kategori | Açıklama | Amaç | Kimlikle Bağlı mı? | Takip İçin mi? |
|---|---|---|---|---|
| İletişim Bilgileri — E-posta ve Ad | Kullanıcı ve taraf tanımı, tek kullanımlık onay kodu | Uygulama İşlevselliği | Evet | Hayır |
| İletişim Bilgileri — Fiziksel Adres | Taşınmazın açık adresi, kat/daire ve ili | Uygulama İşlevselliği | Evet | Hayır |
| Kullanıcı İçeriği — Fotoğraf/Video & Notlar | Oda fotoğrafları/videoları, hasar notları, sayaç ve depozito kayıtları | Uygulama İşlevselliği | Evet | Hayır |
| Kimlik Bilgileri — Kullanıcı Kimliği | Sunucu kullanıcı kimliği / Apple `sub` eşleştirmesi | Uygulama İşlevselliği | Evet | Hayır |
| Yaklaşık Konum (Yalnız iOS, isteğe bağlı) | Kullanıcı "Konumdan doldur" düğmesine basarsa yalnız il/ilçe metni | Uygulama İşlevselliği | Evet (mülk iliyle kaydedilirse) | Hayır |
| Kısmi IP (Yalnız web onayında ilk iki oktet) | Karşı taraf onay kaydı bütünlüğü (tam IP saklanmaz) | Uygulama İşlevselliği | Hayır | Hayır |

> **Android notu:** Android uygulaması konum izni istemez; Google Play Data Safety formunda Konum "Toplanmıyor" olarak işaretlenmelidir.

## Hesap ve Veri Silme (App Store 5.1.1(v) & Google Play)
- Uygulama içi: **Ayarlar > Hesabı ve tüm kayıtları kalıcı olarak sil** (önce sunucu veritabanı + `auth_otps` + medya dosyalarını siler, sunucu onayı gelmeden yerel veriyi silip bulutu sahipsiz bırakmaz).
- Web ve iletişim: `https://kirakanit.kutluhangil.dev/gizlilik` · `destek@kutluhangil.dev`
