# KiraKanıt — App Store Connect & Google Play Release Metadata

- **Doğrulama Tarihi:** 31 Aralık 2026
- **App Store Karakter Sınırları (Apple Resmi Dokümanı):**
  - App Name: ≤ 30 karakter
  - Subtitle: ≤ 30 karakter
  - Promotional Text: ≤ 170 karakter
  - Keywords: ≤ 100 bayt (virgülle ayrılmış, boşluksuz)
  - Description: ≤ 4.000 karakter (düz metin)

---

## 1. App Information (App Store Connect)

| Alan | Değer |
|---|---|
| **App Name** | `KiraKanıt` (9/30) |
| **Subtitle (TR)** | `Çift Onaylı Teslim Tutanağı` (27/30) |
| **Bundle ID** | `dev.kutluhangil.kirakanit` |
| **SKU** | `<APP_STORE_SKU_OR_KIRAKANIT_IOS_001>` |
| **Primary Language** | `Turkish` (`tr`) |
| **Primary Category** | `Utilities` (Yardımcı Programlar) |
| **Secondary Category** | `Lifestyle` (Yaşam Tarzı) veya `Productivity` |
| **Age Rating** | `4+` *(App Store Connect anketiyle doğrulanacak)* |
| **Pricing** | `Free` + In-App Purchase (`dev.kutluhangil.kirakanit.report_pack` — TL fiyatı `<BELİRLENECEK>`) |
| **Availability / Regions** | `Türkiye` (veya tüm bölgeler — ürün kararı) |
| **Copyright** | `© 2026 Kutluhan Gül` |
| **EU DSA Trader Status** | `<AB'de dağıtılacaksa App Store Connect'te beyan edilecek>` |
| **Export Compliance** | `ITSAppUsesNonExemptEncryption = false` (Info.plist'te tanımlı) |

---

## 2. Metadata Metinleri (Türkçe — Birincil)

### Promotional Text (144 / 170 karakter)
```text
Eve girerken ve çıkarken oda oda fotoğraflı, SHA-256 parmak izli, depozito ve sayaç kayıtlı kira teslim tutanağınızı dakikalar içinde hazırlayın.
```

### Description (1.425 / 4.000 karakter)
```text
Eve girerken taşınmazın durumunu oda oda kayda geçirin, çıkışta giriş fotoğraflarıyla yan yana karşılaştırarak elinizde düzenli ve tarihli bir durum kaydı bulundurun.

• Akıllı daire şablonu ve rehberli çekim: 1+0'dan dublekse, boş veya eşyalı daire şablonları; canlı kamera vizörü üstünde rehber ve çıkış çekiminde giriş fotoğrafının %30 şeffaf hayalet kılavuzu.
• Türkiye kira ve depozito detayları: Boya/badana durumu, çelik kapı/bina tag/otopark kumandası/site kartı envanteri, depozito kaydı (TL/USD/EUR/Gram Altın), aidat/fatura borçsuz devir, kombi/rutubet/pimapen kontrolü ve çıkışta TBK md. 335 anahtar teslim şerhi.
• Hasar işaretleme ve sayaçlar: Fotoğraf üzerinde daire ile işaretle, şiddet seç; elektrik, su ve doğalgaz sayaçları ile tesisat numaralarını cihaz içi OCR destekli kaydet.
• Bütünlüğü doğrulanabilen kayıt: Her fotoğrafın SHA-256 parmak izi ve sunucu alış zaman kaydı tutanağa işlenir; onaylanan sürüm kilitlenir, değişiklik yeni sürüm açar.
• Uygulama gerektirmeyen karşı taraf onayı: Ev sahibi veya kiracı WhatsApp'tan gelen web bağlantısından tutanağı inceler, tek kullanımlık e-posta koduyla onaylar veya itiraz notu ekler.
• Çıkışta yan yana karşılaştırma: Giriş ve çıkış fotoğraflarını aynı açıyla karşılaştır; girişte kayıtlı hasarlar "Girişte vardı" rozetiyle taşınır.
• Türkçe PDF tutanak ve doğrulama QR kodu: Oda fotoğrafları (üstünde hasar daireleriyle), hasar listesi, sayaçlar, demirbaşlar, parmak izi eki, bağımsız QR doğrulama ve isteğe bağlı ıslak imza alanları tek PDF'te.

Önemli hukuki sınır: KiraKanıt bir hukuki danışmanlık hizmeti, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza/zaman damgası üretmez; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilecek, bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli durum kaydı tutar.
```

### Keywords (98 / 100 bayt)
```text
kira,teslim,tutanak,depozito,kiracı,ev sahibi,anahtar,tahliye,sayaç,emlak,hasar,kontrat
```

### URL'ler
- **Privacy Policy URL:** `https://kirakanit.kutluhangil.dev/gizlilik` (Doğrulandı: HTTPS 200)
- **Support URL:** `https://kirakanit.kutluhangil.dev` (ve destek e-postası `destek@kutluhangil.dev`)
- **Marketing URL (isteğe bağlı):** `https://kirakanit.kutluhangil.dev`

---

## 3. Ekran Görüntüsü ve App Preview Planı

- **App Preview Video:** Zorunlu değildir (v1.0 için atlanabilir).
- **Mevcut alfa kanalsız (`hasAlpha: no`) görseller:**
  - `docs/store/screenshots/iphone-6.9-main.png` (`1320×2868` — **6.9" iPhone zorunlu App Store çözünürlüğü hazır**)
  - `docs/store/screenshots/ipad-pro-13-split.png` (`2064×2752` — iPad Pro 13" uyumlu)
  - `docs/store/screenshots/iphone-18-pro-main.png` (`1206×2622` — 6.3" iPhone Pro)
  - `docs/store/screenshots/iphone-duo-cover.png` (`1398×2034`)
- **İsteğe Bağlı Ek 6.9" Ekran Görüntüleri (dönüşüm artışı için önerilen):**
  - Ana ekran hazır (`iphone-6.9-main.png`); ek olarak rehberli kamera, hasar işaretleme, yan yana karşılaştırma ve PDF önizleme ekranları `1320×2868` olarak eklenebilir.
