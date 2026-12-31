# App Store & Google Play İnceleme Notu

## İlk Açılış ve Demo Modu (Giriş / Dış Bağımlılık Gerektirmez)
- Uygulama ilk açıldığında tanıtım ekranı açılır.
- İnceleme için giriş yapmadan **"Örnek tutanakla incele"** düğmesine dokunarak hazır örnek mülkü (**Kadıköy daire · Giriş Tutanağı**, 7/9 alan çekilmiş, Salon ve Mutfak hasar notlu, SHA-256 manifest özeti hesaplı) açabilirsiniz; ya da **"İlk giriş tutanağını oluştur"** ile sıfırdan kendi mülkünüzü oluşturabilirsiniz.
- Yeni mülk oluşturmak için sağ üstteki `+` butonuna, rehberli 6 adımlı oda çekimi için alt sağdaki kamera butonuna veya herhangi bir oda satırına dokunabilirsiniz.
- **Karşılaştır** sekmesinden "Çıkış tutanağı başlat" seçeneğiyle girişteki hasarların "Girişte vardı" rozetiyle çıkış tutanağına taşındığı görülebilir.
- **PDF Dışa Aktarma:**
  - iOS: **Ayarlar > Tutanak ve Satın Alma > PDF tutanak önizle ve dışa aktar**
  - Android: **Ayarlar > PDF tutanak oluştur ve paylaş**
- Web karşı taraf onay akışı önizlemesi: `https://kirakanit.kutluhangil.dev/onay/demo` (örnek doğrulama kodu: `123456`).
- Bağımsız parmak izi doğrulama önizlemesi: `https://kirakanit.kutluhangil.dev/dogrula/demo`.

## Hukuki Beyan
KiraKanıt hukuki danışmanlık, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza/zaman damgası sağlamaz; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli durum kaydı tutar.

## Satın Alma Modeli (v1.0)
- İlk tutanak taslağı ve ilk 2 oda çekimi ücretsizdir.
- Sınırsız oda, tam PDF dışa aktarma, karşı taraf web onayı ve çıkış karşılaştırması tek seferlik satın alımla (`dev.kutluhangil.kirakanit.report_pack`, Non-Consumable) açılır. v1.0 sürümünde otomatik yenilenen abonelik yoktur.
- Satın alımları geri yükle düğmesi iOS'ta **Ayarlar > Tutanak ve Satın Alma**, Android'de **Ayarlar > Tutanak paketi ve satın alımları geri yükle** altındadır.
- Destek ve gizlilik: `https://kirakanit.kutluhangil.dev/gizlilik` · `destek@kutluhangil.dev`
