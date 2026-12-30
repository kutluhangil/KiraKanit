# KiraKanıt — Hukuki Mevzuat ve İçtihat İnceleme Raporu

> **Tarih:** 30 Aralık 2026
> **Kapsam:** 6098 sayılı TBK (md. 316, 334, 335), 6100 sayılı HMK (md. 198, 199, 200, 202, 205, 400), 5070 sayılı Elektronik İmza Kanunu (md. 3/h), 6502 sayılı TKHK (md. 61) ve 6698 sayılı KVKK (7499 sayılı Kanun 2024 değişiklikleri, md. 5, 9, 10, 11) ile yerleşik Yargıtay ilkeleri taranarak hazırlanmıştır.
> **Not:** Bu inceleme, mevzuat ve kamuya açık Yargıtay içtihatlarına dayanan ürün uyum değerlendirmesidir; bireysel uyuşmazlıklarda avukatlık/hukuki mütalaa yerine geçmez.

---

## 1. İncelenen 5 Kritik Soruya Net Yanıtlar

### Soru 1 — 6502 sayılı TKHK md. 61 ve Reklam Kurulu açısından "delil / değiştirilemez" ifadeleri güvenli mi?
- **Bulgu:** 6502 sayılı TKHK md. 61 ve Reklam Kurulu kararlarına göre ticari tanıtımda ana vaat abartılı ("kesin kanıt", "değiştirilemez belge", "mahkemede geçerli") verilip kritik sınırlar dipnota veya küçük sorumluluk reddi metnine bırakılırsa **aldatıcı reklam** sayılır; genel sorumluluk reddi beyanı tek başına koruma sağlamaz.
- **Uygulanan Düzeltme:**
  - Uygulama, web, PDF ve mağaza metinlerinden mutlak vaat içeren **"değiştirilemez kanıt"** / **"değiştirilemez kayıt"** ifadeleri çıkarıldı.
  - Yerine teknik olarak doğru ve dürüst ifade kondu: **"Bütünlüğü SHA-256 parmak iziyle doğrulanabilen, tarihli ve çift onaylı durum kaydı"**.
  - Hukuki sınır ("noter tasdiki, 5070 sayılı nitelikli e-imza veya kesin delil değildir; HMK md. 199 kapsamında takdiri delil olarak değerlendirilebilir") yalnızca dipnotta değil; karşılama ekranında, onay ekranında, PDF kapağında ve mağaza açıklamasında belirgin biçimde yer alır.

### Soru 2 — E-posta OTP + Kısmi IP + `manifest_sha256` HMK kapsamında ne sağlar? SMS OTP şart mı?
- **Bulgu:**
  - **HMK md. 199** fotoğraf, görüntü, e-posta ve elektronik ortamdaki verileri açıkça **"belge"** sayar.
  - **HMK md. 198** uyarınca bu belgeler **takdiri delil**dir; kesin delil (senet) statüsü yalnızca ıslak imza (**HMK md. 205/1**) veya 5070 sayılı güvenli elektronik imza (**HMK md. 205/2**) ile doğar.
  - Karşı tarafın doğruladığı e-posta üzerinden verdiği onay ve itiraz kayıtları, **HMK md. 202** kapsamında **"delil başlangıcı"** niteliği taşıyabilir; karşı taraf inkâr ederse mahkeme bilirkişi incelemesiyle bütünlük (SHA-256), sunucu zamanı ve log tutarlılığını inceler.
  - SMS OTP eklemek tek başına belgeyi "kesin delil" (senet) yapmaz; SMS yalnızca kimlik doğrulama katmanını ek maliyetle güçlendirir.
- **Karar ve Uygulanan Güçlendirme:**
  - MVP'de e-posta tek kullanımlık kodu + kısmi IP öneki + `manifest_sha256` yeterlidir; SMS zorunlu değildir.
  - **Büyük hukuki artı:** PDF onay sayfasının altına **isteğe bağlı ıslak imza alanları** (Kiracı / Ev Sahibi / Tarih) eklendi. Taraflar isterse çıktıyı alıp ıslak imza atarak belgeyi **HMK md. 205/1** kapsamında yazılı belge/adi senet gücüne taşıyabilir.
  - **Hukuka uygunluk (Yargıtay eşiği):** Yargıtay gizli veya özel hayatı ihlal eden kayıtları hukuka aykırı delil sayarak reddeder. Taraf beyanına *"fotoğraf ve videoların tarafların bilgisi dâhilinde, yalnızca taşınmazın teslim/tahliye durumunu belgelemek amacıyla çekildiği"* ibaresi eklendi.

### Soru 3 — 5070 sayılı Kanun md. 3/h & RFC 3161 (Kamu SM) Zaman Damgası MVP'de şart mı?
- **Bulgu:** 5070 sayılı Kanun md. 3/h'ye göre **"zaman damgası"** yalnızca BTK tarafından yetkilendirilmiş bir Elektronik Sertifika Hizmet Sağlayıcısı (ESHS, ör. TÜBİTAK Kamu SM) tarafından üretilen kriptografik veridir. Özel bir uygulama sunucusunun tuttuğu saat kaydı kanuni "nitelikli zaman damgası" değildir.
- **Karar ve Uygulanan Düzeltme:**
  - Sunucu saat kaydı hiçbir yerde "resmî/nitelikli zaman damgası" olarak adlandırılmaz; **"sunucu alış zaman kaydı"** ifadesi kullanılır.
  - İki tarafın aynı gün onayladığı teslim tutanağında sunucu kayıt zamanı + e-posta onay logu + isteğe bağlı ıslak imza pratikte yüksek takdiri delil değeri taşır; ücretli Kamu SM / RFC 3161 TSA entegrasyonu **v1.1** opsiyonel özelliği olarak kalır.

### Soru 4 — Çıkış tutanağında "Girişte vardı" taşınması ve TBK md. 316 / 334 / 335 uyumu
- **Bulgu:**
  - **TBK md. 316 & 334:** Kiracı olağan kullanımdan doğan eskime ve bozulmalardan (olağan yıpranma) sorumlu tutulamaz; yalnızca hor kullanımdan sorumludur. Yargıtay yerleşik içtihatlarına göre ev sahibi hor kullanımı ispatlamakla yükümlüdür ve zarar hesabında mutlaka **yıpranma payı (eskime/amortisman indirimi)** düşülür.
  - **TBK md. 335 (Kritik madde):** Kiraya veren, geri verme anında taşınmazı gözden geçirmek ve kiracının sorumlu olduğu eksiklikleri **hemen yazılı olarak bildirmek** zorundadır; aksi hâlde kiracı sorumluluktan kurtulur. Uyuşmazlık hâlinde gecikmeden Sulh Hukuk Mahkemesi'nden **delil tespiti (HMK md. 400)** istenmesi gerekir; tahliyeden aylar sonra yapılan tek taraflı tespitler Yargıtay'ca hükme esas alınmaz.
- **Uygulanan Düzeltme:**
  - Çıkış tutanağı beyanına *"Giriş tutanağından aktarılan ve 'Girişte vardı' olarak işaretlenen kayıtların, giriş tarihli tutanakla birlikte incelendiği"* şerhi eklendi.
  - PDF son sayfasına TBK md. 334 (olağan yıpranma), TBK md. 335 (tahliyede hemen yazılı bildirim külfeti) ve HMK md. 400 (uyuşmazlıkta mahkeme delil tespiti) bilgilendirme notu eklendi.

### Soru 5 — KVKK 2024 Değişiklikleri (7499 sayılı Kanun, md. 9) ve Ev Sunucusuna Geçişin Hukuki Avantajı
- **Bulgu:** 1 Haziran 2024'te yürürlüğe giren **KVKK md. 9** değişikliğiyle yurt dışına (ör. AB Frankfurt Supabase) düzenli bulut aktarımı için eski "açık rıza" yolu kapatılmış; yeterlilik kararı bulunmadığından **KVKK Standart Sözleşme** imzalanıp **5 iş günü içinde Kurum'a bildirilmesi** zorunlu hâle getirilmiştir (aksi idari para cezası sebebidir).
- **Mimari Karar (Yurt İçi Barındırma):**
  - Arka uç Supabase (AB Frankfurt) yerine doğrudan Türkiye'deki **ev sunucusu (`macmini-server`, `kirakanit.kutluhangil.dev`)** üzerine taşındı.
  - Böylece tüm tutanaklar, fotoğraflar, videolar, hasar kayıtları ve onaylar **Türkiye içinde** saklanır; düzenli yurt dışı veri depolama aktarımı ortadan kalkar.
  - Veri işleme şartları **KVKK md. 5/2(c)** (sözleşmenin kurulması/ifası) ve **md. 5/2(e)** (hakkın tesisi, kullanılması veya korunması) kapsamında yürütülür.
  - Yalnızca Cloudflare ağ yönlendirmesi (geçici şifreli aktarım, kalıcı depolama yok) ve tek kullanımlık doğrulama kodu e-posta gönderimi (yalnız e-posta adresi ve 6 haneli kod; fotoğraf/adres içermez) aydınlatma metninde şeffaf biçimde belirtilir.
  - **KVKK md. 10** aydınlatma metni ve **md. 11** ilgili kişi hakları (`destek@kutluhangil.dev`) hem web `/gizlilik` sayfasına hem tutanak belgelerine işlendi.

---

## 2. Özet Uyum Kontrol Listesi

| Alan | Risk | Alınan Önlem |
|---|---|---|
| 6502 TKHK md. 61 | "Değiştirilemez kanıt" abartılı reklam riski | "Bütünlüğü SHA-256 parmak iziyle doğrulanabilen tarihli durum kaydı" diline geçildi; sınır her ekranda görünür |
| 5070 sayılı Kanun | Sunucu saatinin "nitelikli zaman damgası" sanılması | "Sunucu alış zaman kaydı" terimi kullanıldı; 5070 e-imza / noter olmadığı açıkça belirtildi |
| HMK md. 199 / 202 / 205 | Takdiri delil sınırı ve hukuka uygunluk | Hukuka uygun çekim beyanı + PDF'te isteğe bağlı ıslak imza satırları eklendi |
| TBK md. 316 / 334 / 335 | Tahliyede bildirim süresi ve olağan yıpranma | TBK md. 335 yazılı bildirim ve HMK md. 400 uyarısı PDF ekine işlendi |
| KVKK md. 9 (2024) | Yurt dışı Supabase için Standart Sözleşme yükümlülüğü | Tüm veritabanı ve medya depolaması Türkiye'deki sunucuya taşındı; md. 10 & md. 11 aydınlatması yazıldı |
