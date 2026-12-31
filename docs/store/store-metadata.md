# Mağaza metinleri

App Store Connect ve Play Console'a buradan kopyalanır. Uzunluklar `python3 tools/check-store.py` ile denetlenir.
Görseller: `docs/store/screenshots/` (üretici `tools/gen-store-images.mjs`), simge `docs/store/play/icon-512.png` (üretici `tools/gen-icons.mjs`).

## Türkçe

### Ad (30)
```text
KiraKanıt
```

### Alt başlık (30, App Store)
```text
Kira giriş çıkış tutanağı
```

### Kısa açıklama (80, Google Play)
```text
Kiralık evi oda oda fotoğrafla, iki taraf onaylasın, çıkışta karşılaştır.
```

### Tanıtım metni (170, App Store)
```text
Eve girerken ve çıkarken odaları fotoğrafla. Karşı taraf uygulama kurmadan bağlantıdan onaylar, tutanak kilitlenir.
```

### Açıklama (4000)
```text
Eve girdiğin gün kimse duvarlara bakmaz. Çıkarken ise herkes farklı hatırlar.

KiraKanıt, kiralık evin ilk hâlini oda oda kaydeder. Çektiğin her oda, ekrandaki üç boyutlu maketin bir odasını ayağa kaldırır. İki taraf onaylayınca maketin çatısı kapanır ve o sürüm kilitlenir.

ODA ODA ÇEK
Ev tipini seç, odalar hazır gelsin. Her odada altı adım var: genel açı, duvarlar, zemin, tavan, kapı ve pencereler, cihazlar. Fotoğraf çekebilir ya da kısa video ekleyebilirsin.

HASARI İŞARETLE
Çiziği, kırığı ya da lekeyi fotoğrafın üstünde daire içine al ve kısa bir not yaz. Girişte var olan hasarı ayrıca belirtirsin.

SAYAÇ, ANAHTAR, DEPOZİTO
Elektrik, su ve doğalgaz endekslerini fotoğraftan oku. Anahtarları, kartları, boya durumunu, aidatı ve depozitoyu aynı tutanağa yaz.

BİRLİKTE ONAYLA
Telefonu elden ele verin ya da karşı tarafa bağlantı gönder. Karşı taraf uygulama kurmaz: tarayıcıda tutanağı inceler, e-postasına gelen kodla onaylar ya da itirazını yazar.

ÇIKIŞTA KARŞILAŞTIR
Kamera, girişte çektiğin fotoğrafı silik bir kılavuz olarak gösterir. Aynı açıdan çekersin. Girişte olan hasar ile yeni olan yan yana ayrılır.

TEK PDF
Fotoğraflar, hasar listesi, sayaçlar ve onaylar tek belgede toplanır. Her fotoğrafın SHA-256 parmak izi vardır. PDF'teki QR kod, parmak izini sunucudaki kayıtla karşılaştırır. PDF Türkçedir.

VERİLERİN
Hesap açmadan kullanabilirsin; kayıtlar telefonunda kalır. Bağlantıyla onay ve sunucu yedeği için hesap açarsan fotoğraflar Türkiye'deki sunucumuzda da saklanır. Hesabını uygulamadan silersen sunucudaki kayıtlar da silinir. Reklam ve takip yoktur.

ÜCRET
İlk iki oda ücretsizdir. Tutanak Paketi bütün odaları, PDF'i, bağlantıyla onayı ve karşılaştırmayı açar. Bir kez alınır, abonelik değildir.

HUKUKİ SINIR
KiraKanıt noter tasdiki yapmaz, 5070 sayılı Kanun kapsamında e-imza ya da zaman damgası üretmez ve hukuki danışmanlık vermez. Takdiri delil olarak değerlendirilebilecek tarihli bir durum kaydı tutar; kararı mahkeme verir.
```

### Anahtar kelimeler (100, App Store)
```text
depozito,kiracı,ev sahibi,teslim,hasar,tahliye,sayaç,anahtar,emlak,daire,fotoğraf,demirbaş,taşınma
```

### Yenilikler (500)
```text
İlk sürüm: oda oda çekim, hasar işaretleme, iki taraf onayı, giriş ve çıkış karşılaştırması, PDF tutanak.
```

## English

### Name (30)
```text
KiraKanıt: Rental Report
```

### Subtitle (30, App Store)
```text
Move-in and move-out record
```

### Short description (80, Google Play)
```text
Photograph a rental room by room, get both sides to approve, compare later.
```

### Promotional text (170, App Store)
```text
Photograph the rooms when you move in and when you move out. The other side approves from a link, without installing the app, and the report locks.
```

### Description (4000)
```text
Nobody looks at the walls on the day they move in. On the day they move out, everyone remembers something different.

KiraKanıt records a rented home as it was on day one, room by room. Every room you capture stands up in a 3D paper model on your screen. When both sides approve, the roof closes and that version locks.

CAPTURE EACH ROOM
Pick the type of home and the rooms are ready. Each room has six steps: wide view, walls, floor, ceiling, doors and windows, appliances. Take photos or add a short video.

MARK THE DAMAGE
Circle a scratch, a crack or a stain on the photo and add a short note. You can say it was already there at move-in.

METERS, KEYS, DEPOSIT
Read electricity, water and gas meters from a photo. Keep keys, cards, paint, building dues and the deposit in the same report.

APPROVE TOGETHER
Pass the phone around or send the other side a link. They install nothing: they review the report in a browser, then approve with a code sent to their email or write what they object to.

COMPARE AT MOVE-OUT
The camera shows your move-in photo as a faint guide, so you shoot from the same angle. Damage that was there at move-in is kept apart from what is new.

ONE PDF
Photos, damage, meters and approvals come together in one document. Every photo has a SHA-256 fingerprint, and the QR code in the PDF checks it against the record on the server. The PDF is in Turkish.

YOUR DATA
You can use the app without an account; records stay on your phone. If you sign in for approval links and server backup, photos are also stored on our server in Türkiye. Deleting your account in the app deletes the records on the server too. No ads, no tracking.

PRICE
The first two rooms are free. The Report Pack unlocks every room, the PDF, approval by link and comparison. It is a one-time purchase, not a subscription.

LEGAL LIMITS
KiraKanıt does not notarise documents, does not create an e-signature or timestamp under Turkish Law No. 5070 and does not give legal advice. It keeps a dated condition record that a court may weigh as evidence at its discretion.
```

### Keywords (100, App Store)
```text
deposit,tenant,landlord,inspection,inventory,checklist,damage,apartment,flat,handover,photo,lease
```

### What's new (500)
```text
First release: room-by-room capture, damage notes, two-sided approval, move-in and move-out comparison, PDF report.
```

## Ortak alanlar

| Alan | Değer |
|---|---|
| Bundle ID / uygulama kimliği | `dev.kutluhangil.kirakanit` |
| SKU | `kirakanit-ios` |
| Birincil dil | Türkçe (ek dil: İngilizce) |
| Kategori | App Store: Utilities, ikincil Productivity. Google Play: House & Home |
| Yaş derecesi | Anket yanıtlarının hepsi "yok"; kullanıcı içeriği herkese açık değildir |
| Fiyat | Ücretsiz, uygulama içi ürün `dev.kutluhangil.kirakanit.report_pack` (tek seferlik) |
| Ülkeler | Türkiye |
| Gizlilik | https://kirakanit.kutluhangil.dev/gizlilik (EN: https://kirakanit.kutluhangil.dev/en/privacy) |
| Destek ve tanıtım | https://kirakanit.kutluhangil.dev (EN: https://kirakanit.kutluhangil.dev/en) |
| Destek e-postası | destek@kutluhangil.dev |
| Telif | 2026 Kutluhan Gül |
| Şifreleme | `ITSAppUsesNonExemptEncryption = false` (yalnız HTTPS ve özet hesabı) |

## Uygulama içi ürün

| Dil | Ad (30) | Açıklama (45) |
|---|---|---|
| Türkçe | Tutanak Paketi | Bütün odalar, PDF, bağlantıyla onay |
| English | Report Pack | Every room, PDF, approval by link |
