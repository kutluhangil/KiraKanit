# App Store & Google Play İnceleme Notu

## Demo Modu (Giriş / Dış Bağımlılık Gerektirmez)
- Uygulama açıldığında hazır örnek mülk (**Kadıköy daire · Giriş Tutanağı**, 9 alanın 7'si çekilmiş, Salon ve Mutfak hasar notlu, SHA-256 manifest özeti hesaplı) doğrudan görüntülenir.
- Yeni mülk oluşturmak için sağ üstteki `+` butonuna, rehberli 6 adımlı oda çekimi için alt sağdaki kamera butonuna veya herhangi bir oda satırına dokunabilirsiniz.
- **Karşılaştır** sekmesinden "Çıkış tutanağı başlat" seçeneğiyle girişteki hasarların "Girişte vardı" rozetiyle çıkış tutanağına taşındığı görülebilir.
- **Ayarlar > PDF tutanak önizle ve dışa aktar** adımı Türkçe karakterli ve SHA-256 parmak izli PDF üretir.
- Web karşı taraf onay akışı önizlemesi: `https://kirakanit.kutluhangil.dev/onay/demo` (örnek doğrulama kodu: `123456`).

## Hukuki Beyan
KiraKanıt hukuki danışmanlık, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza sağlamaz; kullanıcıların delil olarak sunabileceği zaman damgalı ve SHA-256 parmak izli kayıt tutmasını sağlar.

## Satın Alma Modeli
- İlk tutanak taslağı ve ilk 2 oda ücretsizdir.
- Tam PDF dışa aktarma ve karşı taraf onay paylaşımı tek seferlik tutanak paketi (`dev.kutluhangil.kirakanit.report_pack`) ile açılır.
- Satın alımları geri yükle düğmesi **Ayarlar > Tutanak ve Satın Alma** altında yer alır.
