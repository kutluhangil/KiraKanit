# KiraKanıt · kirakanit-plan.md

> Çift onaylı kira teslim tutanağı. Eve girişte ve çıkışta oda oda fotoğraf ve video, zaman damgası, iki tarafın kendi telefonundan onayı, Türkçe PDF tutanak; çıkışta giriş fotoğraflarıyla yan yana karşılaştırma.

| | |
|---|---|
| Uygulama adı | KiraKanıt (mağaza taraması tamam: TR App Store / Play temiz) |
| Platform | iOS (SwiftUI, Liquid Glass) + Android (Compose, Material 3 Expressive) |
| Katlanabilir | iPhone Duo + Android Fold |
| Tasarım | Claude Design tuvali: https://claude.ai/artifact/FD4SrMaLPSakoznCZLrQu7 |
| Belgenin tarihi | 22 Aralık 2026 |
| Güven etiketleri | [Certain] kanıtlı · [Likely] güçlü çıkarım · [Guessing] boşluk dolduruyor |

**Rahatsız edici gerçek önce:** Bu fikir eşsiz değil; dünyada bu alan kalabalık (MoveProof, ProofMi, RoomProof, Tenant Inspect, zInspector). Yaptığın şey **Türkiye'ye uyarlama**: Türkçe, Türk hukukuna uygun tutanak dili, iki tarafın onayı. Bu yeterli bir farklılaşma ama "dünyada ilk" diye pazarlanamaz. İkinci gerçek: uygulama **hukuki geçerlilik vaat edemez**. "Delil olarak sunulabilecek zaman damgalı kayıt" der, fazlasını değil.

---

# BÖLÜM A · UYGULAMAYA ÖZEL

## A1. Ürün özeti

- **Tek cümle:** Eve girerken ve çıkarken evin durumunu oda oda kaydet, iki taraf telefonundan onaylasın, depozito tartışmasında elinde tarihli kanıt olsun.
- **Kim için:** Kiracılar (birincil), ev sahipleri, küçük emlak ofisleri.
- **Neden şimdi:**
  - [Certain] Mayıs 2026'da haberlere yansıyan Yargıtay kararına göre olağan kullanımdan doğan yıpranma (solmuş boya, küçük çizikler) depozitodan kesilemiyor; kötü kullanımı ev sahibinin ispat etmesi gerekiyor (TBK md. 316 ve 334'e dayanarak). İspat belgeye bağlı.
  - [Certain] Hukuk büroları Word/PDF "anahtar teslim tutanağı" örnekleri dağıtıyor (Ekim 2026). İhtiyaç bugün kâğıtla karşılanıyor.

## A2. İşler

1. Taşınırken evin mevcut hasarlarını kayda geçirmek ("bu çizik benden önce vardı").
2. Ev sahibinin de aynı kaydı görüp onaylaması.
3. Çıkışta giriş haliyle karşılaştırıp depozito konuşmasını belgeyle yapmak.
4. Sayaç değerlerini (elektrik, su, doğalgaz) tarihli kaydetmek.
5. Demirbaş listesi (beyaz eşya, perdeler, anahtar sayısı).

## A3. Rakipler

| Rakip | Durum | Eksik |
|---|---|---|
| MoveProof, ProofMi, RoomProof, Tenant Inspect, zInspector, TenantDesk | Kalabalık, olgun | İngilizce; ABD/İngiltere/Avustralya formatı; Türk tutanak dili ve iki taraflı onay akışı yok |
| EvimAI (Play, 10+ indirme, Aralık 2026) | Kira yönetimi, e-Devlet onaylı ilan ve sözleşme vurgusu | Tanıtımında teslim tutanağı yok |
| BOA Kira Takip, Landager | Kira takibi / yönetici yazılımı (Landager'da durum fotoğrafı var) | Tüketici odaklı çift onay yok |
| Hukuk bürolarının Word şablonları | Ücretsiz, yaygın | Fotoğraf eşleştirme, zaman damgası, karşılaştırma yok |

## A4. Kapsam

**MVP (v1.0)**
- Mülk oluşturma (adres serbest metin, kat/daire), taraflar (ad, rol: kiracı/ev sahibi/emlakçı).
- Oda şablonu (Salon, Mutfak, Banyo, WC, Yatak odası ×n, Balkon, Antre, Sayaçlar, Anahtarlar) + özel oda.
- Oda başına rehberli çekim: geniş açı → duvarlar → zemin → tavan → kapı/pencere → beyaz eşya; video isteğe bağlı (≤ 60 sn).
- Hasar notu: fotoğraf üzerinde işaretleme (daire çiz) + kısa açıklama + şiddet (çizik / kırık / leke / eksik / çalışmıyor).
- Sayaçlar: fotoğraf + okunan değer (OCR, onaylı).
- Demirbaş listesi ve anahtar sayısı.
- Bütünlük: her medya için SHA-256 parmak izi + sunucu zaman damgası + çekim cihazı saati (A7).
- İki taraflı onay: karşı tarafa bağlantı; karşı taraf web'de ya da uygulamada görüp "onaylıyorum" / "itirazım var" (itiraz notuyla).
- PDF tutanak: kapak, taraflar, tarih, oda oda fotoğraflar, hasar listesi, sayaçlar, demirbaşlar, parmak izi eki, onay sayfası.
- Çıkış tutanağı: giriş tutanağından şablon kopyalanır, aynı açılar eşleşir; karşılaştırma ekranı.

**v1.1**
- RFC 3161 zaman damgası (bağımsız TSA) seçeneği.
- Emlakçı paketi (çoklu mülk, logo).
- Etiket uygulamasıyla köprü (cihaz listesi).

**Kapsam dışı (bilerek):** Sözleşme oluşturma, kira tahsilatı, e-imza (Türk hukukunda nitelikli elektronik imza ayrı bir mesele; uygulama "onay" kaydı tutar, imza iddia etmez), depozito hesaplama/öneri.

## A5. Ekranlar

### A5.1 Karşılama
- "Eve girerken evin halini kaydet, çıkarken kanıtın hazır olsun." Altında kısa not: "KiraKanıt bir hukuki belge üretmez; tarihli ve değiştirilemez kayıt tutar."
- "Giriş tutanağı başlat" birincil.

### A5.2 Mülk ve taraflar
- Adres, kat/daire, giriş tarihi; taraflar (ad, rol, telefon ya da e-posta yalnız davet için, isteğe bağlı).

### A5.3 Tutanak (ana sekme)
- Kahraman kart: mülk adı, tutanak türü, "9 alandan 7'si çekildi", oda hapları (tamam: dolu lacivert, eksik: çerçeveli), durum satırı ("Ev sahibinin onayı bekleniyor", turuncu-kahve nokta).
- Oda listesi: foto sayısı, not sayısı, durum.
- **Açık ekran:** sidebar + oda listesi + seçili odanın fotoğraf ızgarası.

### A5.4 Oda çekimi (rehberli)
- Tam ekran kamera; üstte cam (Liquid Glass) adım çipi: "Salon · 2/6 · Duvarlar".
- Her adımda kısa yönerge ve örnek çerçeve silüeti.
- Çekimden sonra küçük önizleme alt şeride düşer.
- "Hasar ekle" butonu: son fotoğrafı açar, parmakla daire çizdirir, not ve şiddet seçtirir.
- Çekim saatleri, konum (yalnız izin verilirse, yalnız il/ilçe düzeyinde PDF'e) ve parmak izi otomatik.
- **Masa duruşu:** üst yarı vizör, alt yarı adım listesi ve çekilenler.

### A5.5 Hasar listesi
- Tüm odaların hasarları, şiddete göre gruplu; her biri fotoğraf küçük resmi + not.

### A5.6 Onay akışı
- "Karşı tarafa gönder": sistem paylaşım sayfası ile bağlantı (uygulama kendisi SMS/e-posta göndermez).
- Karşı taraf web sayfasında (Next.js, macmini-server Docker + Cloudflare Tunnel: kirakanit.kutluhangil.dev) tutanağı salt okunur görür; e-postasına gelen tek kullanımlık kodla kimliğini doğrular; "Onaylıyorum" ya da "İtirazım var + not".
- Onay kaydı: ad, doğrulanan e-posta, zaman, IP'nin yalnız ilk iki okteti, tutanak parmak izi.
- Tutanak onaylandıktan sonra **kilitlenir**; değişiklik yeni sürüm açar, eski sürüm saklanır.

### A5.7 Karşılaştırma (çıkış)
- Oda seç → aynı adımın giriş ve çıkış fotoğrafı yan yana (kompakt ekranda üst/alt, kaydırıcıyla üst üste bindirme).
- Yeni hasar işaretleme; girişte zaten kayıtlı hasar "girişte vardı" rozetiyle.
- **Açık ekran:** iki fotoğraf iki yarıda, katlanma çizgisi tam ortada → fotoğraflar `reservedRegions(.division)` ile çizgiden kaçar.

### A5.8 PDF önizleme ve dışa aktarma
- PDFKit / Android `PdfDocument`; Türkçe karakter gömülü font.
- Dosya adı: `KiraKanit_<il>_<tarih>_<giris|cikis>_v<n>.pdf`.

### A5.9 Ayarlar
- Hesap, yedekleme, veri saklama süresi (varsayılan: çıkıştan 3 yıl sonra sor), dışa aktarma, silme, gizlilik.

## A6. Veri modeli

```sql
create table properties (id uuid primary key default gen_random_uuid(), owner uuid not null references auth.users on delete cascade,
  label text not null, address_text text, created_at timestamptz default now());

create table reports (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references properties on delete cascade,
  kind text not null check (kind in ('move_in','move_out')),
  based_on uuid references reports,          -- çıkış tutanağının girişi
  version int not null default 1,
  status text not null default 'draft' check (status in ('draft','sent','approved','disputed','locked')),
  manifest_sha256 text,                      -- tüm medya parmak izlerinin sıralı birleşiminin özeti
  locked_at timestamptz,
  created_at timestamptz default now()
);

create table parties (id uuid primary key default gen_random_uuid(), report_id uuid references reports on delete cascade,
  name text not null, role text check (role in ('tenant','landlord','agent')), contact_hint text);

create table rooms (id uuid primary key default gen_random_uuid(), report_id uuid references reports on delete cascade,
  name text not null, sort int);

create table media (
  id uuid primary key default gen_random_uuid(),
  room_id uuid references rooms on delete cascade,
  step_key text,                       -- 'walls', 'floor', ... karşılaştırma eşleşmesi için
  kind text check (kind in ('photo','video')),
  storage_path text not null,          -- Supabase Storage, özel bucket
  sha256 text not null,
  captured_at_device timestamptz not null,
  received_at_server timestamptz not null default now(),
  width int, height int
);

create table damages (id uuid primary key default gen_random_uuid(), media_id uuid references media on delete cascade,
  shape jsonb not null, note text, severity text check (severity in ('scratch','broken','stain','missing','not_working')),
  existed_at_move_in boolean default false);

create table meters (id uuid primary key default gen_random_uuid(), report_id uuid references reports on delete cascade,
  kind text check (kind in ('electric','water','gas')), value text, media_id uuid references media);

create table approvals (
  id uuid primary key default gen_random_uuid(),
  report_id uuid references reports on delete cascade,
  party_id uuid references parties,
  decision text check (decision in ('approved','disputed')),
  note text,
  verified_email text,
  ip_prefix text,
  manifest_sha256 text not null,       -- onaylanan sürümün parmak izi
  decided_at timestamptz default now()
);
```

- Storage: özel bucket, imzalı URL (15 dk), karşı tarafın web görünümü yalnız Edge Function üzerinden.
- RLS: sahibi tam yetkili; karşı taraf yalnız Edge Function aracılığıyla ve yalnız davet edildiği tutanak için okuma + onay yazma.

## A7. Bütünlük (kanıt değeri)

1. Fotoğraf çekilir çekilmez cihazda SHA-256 hesaplanır, orijinal dosya yeniden sıkıştırılmadan yüklenir.
2. Sunucu alış zamanını kendisi yazar (`received_at_server`); cihaz saati ayrıca saklanır, büyük fark varsa PDF'de not düşülür.
3. Tutanak gönderilirken tüm parmak izleri sıralanıp `manifest_sha256` üretilir; onay bu değere bağlanır. Sonradan tek bir piksel değişse parmak izi tutmaz.
4. v1.1: `manifest_sha256` için RFC 3161 zaman damgası (bağımsız bir TSA). [Guessing] Kamu SM'nin ücretli zaman damgası hizmeti de değerlendirilebilir; maliyet ve gereklilik bir avukata sorulur.
5. [Likely] C2PA içerik kimlik bilgisi iOS/Android kamerada yaygınlaştıkça eklenebilir; MVP'de yok.
6. PDF'in son sayfasında: her medya için kısa kimlik + parmak izinin ilk 16 karakteri, onaylar, ve "Bu kayıt bir hukuki görüş değildir" notu.

## A8. Tasarım dili: Maket

Kutluhan'ın 31 Aralık 2026'da seçtiği yön. Ev, masanın üstünde duran bir mimari maket gibi görünür: çekilen her oda maketten yükselir, iki taraf onaylayınca çatı kapanır.

| Token | Açık | Koyu |
|---|---|---|
| `color.bg` | nane zemin | #0F2420 |
| `color.surface` | #FFFFFF | #1A3831 |
| `color.ink` | #12312B | #EAF4F0 |
| `color.primary` (eylem) | #CF3D19 | #FF8460, üstünde #2A0E05 |
| Font | Red Hat Display (uygulama ve web) | aynı |

- Kesin değerler `shared/tokens/tokens.json`'dadır; 3B ölçüler `MaketGeometry.swift`, `MaketGeometry.kt` ve `maket.ts`'te aynıdır.
- Sekmeler: Tutanak, Odalar, Karşılaştır, Onay. Ayarlar, Tutanak başlığındaki dişliden açılır; geniş ekranda kenar çubuğu olur.
- PDF, Türkiye'de kullanılacak bir belge olduğu için her dilde Türkçedir.

Ton: açık ve sakin; hukuki sonuç vaat etmez.

## A9. Hareket ve katlanabilir anları

- **Oda tamamlandı:** Oda duvarlarıyla birlikte maketten yükselir (850 ms, odadan odaya 90 ms arayla).
- **Oda seçildi:** Oda 20 birim kalkar (450 ms).
- **İki taraf onayladı:** Çatı hafif taşarak iner ve kapanır (1100 ms).
- **Karşılaştırma:** Sürgü, aynı köşenin giriş ve çıkış hâlini gösterir; çıkışta eşya kaybolur, yeni çatlak belirir.
- **Hareketi azalt:** Bütün geçişler son hâliyle anında gelir.
- **Açık ekran:** İki fotoğraf iki ekran yarısında, katlanma çizgisinde boşluk.

## A10. Gelir

- **Tutanak başına [FİYAT]** (tek seferlik, giriş + çıkış paketi). Kiracı için mantıklı model: yılda bir taşınır.
- **Emlakçı aboneliği [FİYAT]/ay** (v1.1): sınırsız mülk, ofis logosu.
- Ücretsiz deneme: ilk tutanağın taslağı ve 2 oda; PDF ve onay için satın alma.

## A11. Analitik

`report_started (kind)`, `room_completed`, `damage_added (severity)`, `report_sent`, `approval_received (decision)`, `pdf_exported`, `purchase_completed`. Adres, ad, fotoğraf içeriği hiçbir olayda yok.

## A12. Riskler

| Risk | Önlem |
|---|---|
| "Mahkemede geçerli mi?" beklentisi | Her yerde net dil; PDF ve mağaza metninde açıklama; bir avukatın gözden geçirmesi |
| Büyük medya yükleri (video) | Wi-Fi'da yükle seçeneği, arka plan yükleme (iOS `URLSession` background, Android WorkManager), video ≤ 60 sn |
| Karşı taraf uygulama indirmek istemez | Onay web'den, uygulama gerektirmez |
| Kişisel veri (adres, ad, ev içi fotoğraflar) | Özel bucket, imzalı URL, saklama süresi, silme |

## A13. Fazlar

**Faz 0 · Spike** — Parmak izi + yükleme + sunucu zamanı zinciri iki platformda; PDF'te Türkçe karakter ve 150 fotoğraflı belge boyutu; bir avukata tutanak dilinin ilk taslağı. ✅ Aynı dosyanın iki platformda aynı SHA-256'yı verdiği test; 150 fotoğraflı PDF < 40 MB.

**Faz 1 · İskelet** — B3, tokens, sekmeler, katlanabilir iskelet. ✅ Snapshot testleri.

**Faz 2 · Mülk, oda, rehberli çekim** — A5.2-A5.4, yerel kayıt, masa duruşu. ✅ 9 odalık bir ev ≤ 15 dakikada çekilir (deneme).

**Faz 3 · Hasar ve sayaç** — A5.5, işaretleme, sayaç OCR. ✅ İşaret şekli farklı ekran boyutlarında doğru konumda (normalize koordinat).

**Faz 4 · Bulut ve bütünlük** — Supabase Storage, A7, arka plan yükleme. ✅ Bağlantı kopsa da yükleme kaldığı yerden sürer.

**Faz 5 · Onay ve web görünümü** — A5.6, Next.js onay sayfası (macmini-server Docker + Cloudflare Tunnel), e-posta kodu, kilitleme ve sürümleme. ✅ Onaylanan sürüm değişmez; değişiklik yeni sürüm açar.

**Faz 6 · Çıkış ve karşılaştırma** — A5.7, açık ekran karşılaştırması. ✅ Girişte kayıtlı hasar çıkışta "girişte vardı" olarak görünür.

**Faz 7 · PDF, satın alma, cilalama** — A5.8, StoreKit 2 / Play Billing, B9. ✅ PDF ekran okuyucuyla okunabilir (etiketli PDF).

**Faz 8 · Mağaza** — Gizlilik etiketleri, inceleme notu (demo mülk), avukat onaylı metinler.

## A14. Açık sorular

1. Tutanak metninin hukuki dili: hangi avukat gözden geçirecek?
2. RFC 3161 zaman damgası MVP'de mi v1.1'de mi?
3. Karşı tarafın kimlik doğrulaması e-posta kodu yeterli mi, telefon (SMS) gerekir mi? SMS maliyetli ve operatör onayı ister.

## A15. Kaynaklar

- Bigpara, Yargıtay depozito ve boya kararı haberi, 28 Mayıs 2026.
- Avukat sitelerindeki anahtar teslim tutanağı örnekleri (Ekim 2026).
- MoveProof, ProofMi, RoomProof, Tenant Inspect, zInspector, TenantDesk mağaza sayfaları; EvimAI Google Play sayfası (Aralık 2026).
- 6098 sayılı Türk Borçlar Kanunu md. 316 ve 334.


---

---

# BÖLÜM B · ORTAK TEMEL (altı planın hepsinde aynı)

> Bu bölüm altı uygulamanın hepsinde aynıdır. Claude Code bir uygulamada çalışırken yalnızca bu dosyayı okur; başka dosyaya bakmasına gerek yoktur.

## B1. Platform kararı: neden Flutter değil, yerel SwiftUI + Jetpack Compose

**Karar:** iOS tarafı SwiftUI (Swift 6), Android tarafı Kotlin + Jetpack Compose. Arka uç Supabase. İki istemci aynı veri sözleşmesini, aynı tasarım token'larını ve aynı test vektörlerini paylaşır.

**Gerekçe (Aralık 2026 itibarıyla):**

| Konu | Flutter | Yerel (SwiftUI + Compose) |
|---|---|---|
| Liquid Glass | [Certain] Resmî destek yok. Flutter ekibi Cupertino'yu çekirdekten ayırma işini bitirmeden Liquid Glass'a geçmiyor; `cupertino_ui` paketi Ağustos 2026'da hâlâ "yakında" durumundaydı. Topluluk paketleri iki yoldan gidiyor: shader ile taklit (yaklaşık görünüm, GPU maliyeti) ya da yerel platform view (yalnız sarılmış kontroller, uzun listelerde takılma). | `glassEffect`, `GlassEffectContainer`, sistem tab bar ve toolbar'lar doğrudan gelir. Reduce Transparency ve Increase Contrast ayarlarına sistem uyar. |
| Material 3 Expressive | Material kütüphanesi de ayrıştırma bitene kadar beklemede. | [Certain] Compose Material 3 1.5.0 (Aralık 2026) ile expressive bileşenler, şekil değiştiren kontroller ve expressive motion kararlı. |
| iPhone Duo | Flutter'ın `reservedRegions` / menteşe API'lerine erişimi yok; platform kanalı gerekir. | SwiftUI size class, `NavigationSplitView` ve katlanma bölgesi API'leri doğrudan. |
| Android katlanabilir | `display_features` var ama `ListDetailPaneScaffold` muadili yok. | `material3-adaptive`, `NavigationSuiteScaffold`, `ListDetailPaneScaffold`, `FoldingFeature` doğrudan. |
| "Apple uygulamaları kalitesinde motion" | Mümkün ama her şeyi elle yazmak gerekir. | `matchedGeometryEffect`, `navigationTransition(.zoom)`, `symbolEffect`, `sensoryFeedback`, Compose'da `SharedTransitionLayout`, predictive back. |

**Bedeli (rahatsız edici kısım):** İki istemci = iki kat UI kodu. Bunu üç şeyle yönetilebilir tutuyoruz:
1. **Mantık sunucuda ya da veri olarak:** Hesaplama kuralları (enflasyon formülü, akrabalık kuralları, garanti hesabı) ya Supabase Edge Function'da ya da paylaşılan JSON kural dosyasında yaşar. İstemciler bunu yorumlar, yeniden icat etmez.
2. **Ortak test vektörleri:** `shared/fixtures/*.json` içinde "girdi → beklenen çıktı" örnekleri. Hem XCTest hem JUnit aynı dosyayı koşturur. İki platform farklı sonuç verirse test kırılır.
3. **Önce iOS, hemen arkasından Android:** Her fazda önce iOS ekranı biter, aynı fazın içinde Android'e taşınır. Bir platform iki fazdan fazla geride kalamaz.

Bu yükü çok ağır bulursan geri dönüş yolu: Kotlin Multiplatform ile yalnızca alan mantığını paylaşmak (UI yine yerel). Bu plan bunu varsayılan yapmıyor çünkü altı uygulamanın çoğunda paylaşılacak mantık az ve KMP kurulum maliyeti solo geliştirici için yüksek.

## B2. Sürüm hedefleri

| | iOS | Android |
|---|---|---|
| Dil | Swift 6 (strict concurrency) | Kotlin 2.x |
| UI | SwiftUI | Jetpack Compose, Material 3 1.5.x |
| En düşük sürüm | iOS 26.0 (Liquid Glass API'leri) | minSdk 29, targetSdk en güncel |
| Derleme | Xcode 27.1+ ve iOS 27.1 SDK (iPhone Duo iç ekranında letterbox olmaması için şart) | AGP en güncel kararlı |
| Veri | SwiftData (yerel) + Supabase Swift SDK | Room (yerel) + supabase-kt |
| Mimari | Observation (`@Observable`) + feature modülleri (Swift Package) | MVVM + UDF, Hilt, feature modülleri |
| Eşzamanlılık | async/await, actors | Coroutines + Flow |
| Görüntü / OCR | VisionKit / Vision (`RecognizeTextRequest`) | ML Kit Text Recognition v2 (Latin) |
| Ödeme | StoreKit 2 | Play Billing Library (güncel ana sürüm) |
| Analitik | Gizlilik dostu, kendi barındırdığın (bkz. B12) | Aynı |
| Çökme raporu | Sentry (EU bölgesi) ya da yalnız MetricKit | Sentry (EU) ya da Play Vitals |

> [Likely] iOS 26 minimumu bugün kullanıcıların büyük çoğunluğunu kapsar ama bunu yayından önce App Store Connect'teki güncel dağılımla doğrula.

## B3. Depo yapısı (tek repo, iki uygulama)

```
<uygulama>/
├── CLAUDE.md                 # B16'daki şablon
├── kirakanit-plan.md  # bu dosya
├── apps/
│   ├── ios/                  # Xcode projesi, SwiftUI
│   │   ├── App/              # @main, kök navigasyon, ortam
│   │   ├── Features/         # her ekran grubu ayrı Swift Package
│   │   ├── DesignSystem/     # token'lardan üretilen renk, tipografi, boşluk, motion
│   │   ├── Data/             # SwiftData modelleri, Supabase istemcisi, depolar
│   │   └── Tests/
│   └── android/
│       ├── app/
│       ├── core/designsystem # token'lardan üretilen Compose tema
│       ├── core/data         # Room, supabase-kt, depolar
│       ├── feature/*         # her ekran grubu ayrı modül
│       └── build-logic/      # convention plugin'ler
├── shared/
│   ├── tokens/tokens.json    # tek kaynak: renk, tip, boşluk, köşe, motion
│   ├── strings/tr.json, en.json
│   ├── schema/*.json         # API ve kural sözleşmeleri (JSON Schema)
│   └── fixtures/*.json       # ortak test vektörleri
├── supabase/
│   ├── migrations/
│   ├── functions/            # Edge Functions (Deno/TypeScript)
│   └── seed.sql
├── tools/
│   ├── gen-tokens.ts         # tokens.json → Swift + Kotlin
│   └── gen-strings.ts        # strings → Localizable.xcstrings + strings.xml
└── docs/
    ├── design-handoff/       # Claude Design'dan gelen handoff paketi
    └── store/                # mağaza metinleri, ekran görüntüsü planı
```

**Token üretimi:** `tools/gen-tokens.ts` (Node, senin rahat olduğun dil) `tokens.json`'u okuyup `apps/ios/DesignSystem/Tokens.swift` ve `apps/android/core/designsystem/Tokens.kt` üretir. Üretilen dosyalar elle düzenlenmez, başlarında "üretildi, düzenleme" yorumu olur.

## B4. Claude Design kullanımı

1. Bu planın başındaki **Claude Design tuvali** üç çizim tahtası içerir: iPhone ana ekranı (Liquid Glass), Android ana ekranı (Material 3 Expressive) ve iPhone Duo / Android Fold açık ekranı.
2. Tuval bir başlangıç noktasıdır, tüm ekranlar değil. Faz 1'den önce Claude Design'da A5 bölümündeki ekran listesinin geri kalanını da çizdir. İstem: *"Bu tuvaldeki dili koru. A5'teki ekran listesindeki her ekran için iPhone, Android ve açık ekran çizim tahtası ekle. Boş, yükleniyor ve hata durumlarını ayrı çiz."*
3. Tasarım bitince Claude Design'ın **handoff paketi**ni al ve `docs/design-handoff/` altına koy. Claude Code'a: *"docs/design-handoff içindeki paketi ve kirakanit-plan.md'yi oku, Faz 1'i uygula."*
4. HTML çizim tahtaları birebir kod değildir. Ölçüler ve renkler token'lardan gelir; Liquid Glass gerçek uygulamada sistem bileşenidir, CSS taklidi değil.

## B5. Liquid Glass kuralları (iOS)

Apple'ın dili: cam **gezinme katmanıdır**, içerik değildir.

- **Cam olanlar:** tab bar, navigation bar ve toolbar (sistem bileşenleri bunu kendisi yapar), yüzen ana eylem butonu, sheet'ler, menüler, bağlam menüleri, arama alanı.
- **Cam olmayanlar:** liste satırları, kartlar, grafikler, metin blokları. Bunlar opak yüzeylerdir.
- **Cam üstüne cam yok.** Birbirine yakın cam öğeleri `GlassEffectContainer` içinde topla; biçim değiştirirken `glassEffectID` + `@Namespace` ile birbirine aksın.
- **Renk:** `.glassEffect(.regular.tint(accent).interactive())` yalnızca birincil eylemde. Diğer cam öğeleri renksiz.
- **Özel tab bar yazma.** Sistem `TabView` kullan; iOS 27'de arama tab bar'a geri döndü ve özel tab bar'lar bundan geri kalır. Arama gereken uygulamada `Tab(role: .search)` kullan.
- **Erişilebilirlik:** Reduce Transparency açıkken cam opak bir yüzeye döner (sistem yapar; özel `glassEffect` kullandığın yerde `@Environment(\.accessibilityReduceTransparency)` ile kontrol et). Increase Contrast'ta kenar çizgileri belirginleşir.
- **Performans:** Uzun kaydırılan listelerin içinde cam kullanma. Kaydırma sırasında cam yüzey sayısı ekranda 4'ü geçmesin.
- **Simgeler:** SF Symbols, `symbolEffect(.bounce)` / `.replace` geçişleriyle. Özel simge gerekirse SF Symbols şablonuyla çiz.
- [Likely] iOS 27'de Liquid Glass'tan çıkma seçeneği (UIDesignRequiresCompatibility) Nisan 2027'de kalkıyor; bu plan baştan Liquid Glass'la kurulduğu için etkilenmez.

## B6. Material 3 Expressive kuralları (Android)

Android'de Liquid Glass taklidi yapılmaz. Hedef "iOS'un kopyası" değil, **Android'in kendi en iyi hali**: aynı marka renkleri ve aynı motion kalitesi, Material'ın bileşen dili.

- `MaterialExpressiveTheme` ve `MotionScheme.expressive()`.
- Dinamik renk (Material You) **kapalı**: marka renkleri her cihazda aynı. Ayarlarda "Sistem renklerini kullan" seçeneği v1.1'de eklenebilir.
- Ana eylem: `ExtendedFloatingActionButton` (ilk açılışta genişletilmiş, kaydırınca daralır).
- Gezinme: `NavigationSuiteScaffold` (telefonda alt çubuk, katlanabilir/tablette rail).
- Şekil değiştiren butonlar (`ToggleButton`), `ButtonGroup`, `FloatingToolbar`, dalgalı ilerleme göstergesi: anlamlı yerlerde, süs için değil.
- Kenardan kenara (edge-to-edge) zorunlu; `WindowInsets` doğru uygulanır.
- Predictive back açık; özel geri animasyonları `PredictiveBackHandler` ile.
- Bulanıklık gerekiyorsa yalnızca üst çubukta ve API 31+'da `RenderEffect`; altında düz yüzey.

## B7. Motion dili (iki platform)

"Apple uygulamaları kalitesi" ölçülebilir hale getirildi:

| Durum | iOS | Android |
|---|---|---|
| Varsayılan geçiş | `.spring(response: 0.35, dampingFraction: 0.85)` (≈ `.snappy`) | `MotionScheme.expressive()` → `defaultSpatialSpec()` |
| Liste → ayrıntı | `navigationTransition(.zoom(sourceID:in:))` | `SharedTransitionLayout` + `sharedBounds` |
| Kart açılışı | `matchedGeometryEffect` | `sharedElement` |
| Sayı değişimi | `.contentTransition(.numericText())` | `AnimatedContent` + dikey kayma |
| Dokunsal geri bildirim | `.sensoryFeedback(.success / .selection / .impact)` | `HapticFeedbackType.Confirm / SegmentTick` |
| Basma | `.scaleEffect(0.97)` + yay | `Modifier.indication` + şekil değişimi |
| Liste girişi | 30 ms arayla kademeli, 12 pt aşağıdan | Aynı, `animateItem()` |
| Süre bütçesi | Hiçbir geçiş 450 ms'yi geçmez | Aynı |

**Kurallar:**
- Animasyon bilgi taşır (nereden geldi, nereye gitti, ne değişti). Süs için animasyon yok.
- **Reduce Motion / Animasyonları kaldır** açıkken: yay ve kayma yerine 150 ms opaklık geçişi, kademeli giriş yok, otomatik oynayan hiçbir şey yok. iOS'ta `@Environment(\.accessibilityReduceMotion)`, Android'de `Settings.Global.ANIMATOR_DURATION_SCALE == 0` kontrolü.
- 120 Hz ProMotion'da kare düşmesi testi: Instruments "Animation Hitches" ve Android "JankStats"; hedef: hitch oranı < 5 ms/s.

## B8. Katlanabilir ve büyük ekran (iPhone Duo + Android Fold)

**iPhone Duo** [Certain]: 9 Eylül 2026'da tanıtıldı, iOS 27.1 ile geliyor. Dış ekran 5,4", iç ekran 7,6"; iki ekran aynı en-boy oranında.

[Likely] Aşağıdaki API adları Apple'ın "Prepare your app for iPhone Duo" teknik konuşmasına ve geliştirici yazılarına dayanıyor; uygulamadan önce Apple belgelerinde doğrula:
- İç ekran her iki eksende `.regular` size class verir → iPad gibi davran: `NavigationSplitView`.
- Dış ekran normal iPhone gibi: `.compact` genişlik → `NavigationStack` + `TabView`.
- Yönelime göre dallanma yapma; iç ekran `supportedInterfaceOrientations`'ı yok sayar. Yalnız size class'a bak.
- `UIScreen.main.bounds` gibi sabit ölçü kullanma.
- Katlanma çizgisi: `reservedRegions(kind: .division)`. Sistem kapsayıcıları (`NavigationSplitView`, `List`, `ScrollView`, `TabView`) bunu kendisi atlar; **yalnızca elle konumlanan özel bileşenler** (ör. grafik, foto karşılaştırma, ağaç) bu bölgeyi sorgular.
- Menteşe açısı (`onHingeChange`) yalnız görsel efekt için kullanılır, yerleşim için değil.
- Katlarken/açarken durum kaybolmaz: kaydırma konumu, seçili öğe, yarım kalmış form `@SceneStorage` ve model katmanında tutulur.
- Simülatörde dört duruş test edilir: kapalı dikey, kapalı yatay, açık dikey, açık yatay; ayrıca yarı açık geçişler ve yarım genişlikte Split View.

**Android Fold** (Galaxy Z Fold, Pixel Fold vb.):
- `currentWindowAdaptiveInfo()` → `WindowSizeClass`: compact / medium / expanded.
- `NavigationSuiteScaffold` gezinmeyi otomatik değiştirir (alt çubuk ↔ rail).
- Liste + ayrıntı ekranları: `ListDetailPaneScaffold`. Ana içerik + yardımcı panel: `SupportingPaneScaffold`.
- `FoldingFeature` ile **masa duruşu** (yarı açık, yatay menteşe): uygulamaya özel kullanım A9'da.
- Menteşe bölgesine dokunulabilir öğe konmaz.
- Yapılandırma değişiminde (katla/aç) durum `rememberSaveable` ve ViewModel'de korunur; Activity yeniden yaratılması test edilir.
- Emülatör: "7.6 Fold-in with outer display" ve "Pixel Fold" profilleri; gerçek cihaz testi Faz son kontrolünde.

**Ortak kural:** Açık ekranda iki sütun, kapalı ekranda bir sütun. İki sütunlu düzende ayrıntı paneli hiçbir zaman boş kalmaz: seçim yoksa "son görüntülenen" ya da özet gösterilir.

## B9. Erişilebilirlik (yayın engeli sayılır)

- Dynamic Type / yazı boyutu en büyük erişilebilirlik boyutunda (AX5 / %200) hiçbir metin kesilmez; yatay düzenler dikeye döner.
- Tüm dokunma hedefleri ≥ 44×44 pt / 48×48 dp.
- Kontrast: metin 4.5:1, büyük metin ve simgeler 3:1. Renk tek başına bilgi taşımaz (artış/azalış hem renk hem işaret: ▲ ▼ ya da + −).
- Kırmızı/yeşil karşıtlığı kullanılmaz; turuncu/mavi.
- VoiceOver ve TalkBack: her özel bileşende etiket, değer ve ipucu; grafiklerde Audio Graphs (`accessibilityChartDescriptor`) / özet metni.
- Klavye ve harici ekran (iPhone Duo iç ekran + klavye): odak sırası mantıklı.
- Her fazın kabul ölçütünde "VoiceOver ve TalkBack ile uçtan uca geçildi" maddesi vardır.

## B10. Yerelleştirme

- Varsayılan dil Türkçe, ikinci dil İngilizce (uygulamaya göre Almanca eklenebilir).
- Metinler `shared/strings/*.json`'da; `tools/gen-strings.ts` iOS String Catalog (`.xcstrings`) ve Android `strings.xml` üretir.
- Türkçe büyük/küçük harf: `uppercased(with: Locale(identifier: "tr_TR"))` / `uppercase(Locale("tr"))`. "i → İ", "ı → I" hatası test vektörlerinde var.
- Para: `₺` sembolü, binlik ayırıcı nokta, ondalık virgül: sistem `NumberFormatter` / `NumberFormat` ile, elle biçimleme yok.
- Tarih: `Date.FormatStyle` / `DateTimeFormatter.ofLocalizedDate`. Saat dilimi Europe/Istanbul varsayılır ama cihazınki kullanılır.

## B11. Gizlilik, KVKK ve güvenlik

- **Yerel öncelikli:** Veri önce cihazda tutulur; buluta yalnız kullanıcı "yedekle / paylaş" dediğinde gider.
- **Supabase bölgesi:** AB (Frankfurt). Yurt dışına aktarım KVKK md. 9 kapsamında aydınlatma metninde açıkça yazılır.
- **Aydınlatma metni ve açık rıza** ayrı ayrı; rıza kutuları önceden işaretli değil.
- **Row Level Security** her tabloda açık; hiçbir tablo RLS'siz kalmaz. Edge Function'lar `service_role` anahtarını istemciye vermez.
- **Kimlik doğrulama:** Sign in with Apple (iOS'ta zorunlu, başka sosyal giriş varsa), Google ile giriş, e-posta tek kullanımlık kod. Şifre yok.
- **Hesap silme** uygulama içinden (App Store kuralı 5.1.1(v)) ve web'den; silme 30 gün içinde kalıcı.
- **Gizlilik etiketleri:** App Store Privacy Nutrition Label ve Google Play Data Safety formu bu plandaki veri tablosundan doldurulur.
- **Anahtarlar:** iOS Keychain, Android Keystore (EncryptedSharedPreferences yerine DataStore + Tink).
- **Kayıt (log):** Kişisel veri log'a yazılmaz. Sentry'de `sendDefaultPii = false`.
- **Özel nitelikli veri** (sağlık vb.) olan uygulamada ek kurallar A bölümünde.

## B12. Analitik

- Kendi ev sunucundaki (Docker + Cloudflare Tunnel) gizlilik dostu sayaç ya da EntrepreneurLoop Analytics; çerezsiz, kişi kimliksiz olay sayımı.
- Yalnız ürün kararını değiştirecek olaylar: `onboarding_completed`, `core_action_done`, `paywall_shown`, `purchase_completed`, `share_tapped`. Liste A bölümünde uygulamaya göre.
- ATT (App Tracking Transparency) istenmez çünkü takip yok.

## B13. Gelir altyapısı

- iOS: StoreKit 2, `SubscriptionStoreView` ve `ProductView` sistem bileşenleri (Liquid Glass ile uyumlu, inceleme sürecinde sorun çıkarmaz).
- Android: Play Billing; paywall Compose'da.
- Sunucu doğrulaması: App Store Server API ve Play Developer API, Supabase Edge Function'da; abonelik durumu `entitlements` tablosunda.
- Fiyatlar TL olarak bölgesel ayarlanır; fiyat bu planda yazmaz, `[FİYAT]` olarak işaretli. Karar senin.
- "Geri yükle" butonu her paywall'da.
- Reklam yok (AdMob hesabın kapanıyor, bu bir avantaj: reklamsız deneyim satış argümanı).

## B14. Test stratejisi

- **Birim:** Alan mantığı %90+ kapsama. `shared/fixtures` iki platformda da koşar.
- **Snapshot:** iOS `swift-snapshot-testing`, Android Paparazzi/Roborazzi. Her ana ekran: açık/koyu tema, en büyük yazı boyutu, kapalı/açık katlanabilir.
- **UI:** XCUITest ve Compose UI Test ile çekirdek akış uçtan uca.
- **Elle:** Her faz sonunda VoiceOver, TalkBack, Reduce Motion, Reduce Transparency, uçak modu, iPhone Duo simülatörü (4 duruş), Fold emülatörü (masa duruşu dahil).
- **CI:** GitHub Actions; iOS için macOS runner, Android için ubuntu. (Mac Mini'n self-hosted runner olabilir.)

## B15. Mağaza hazırlığı

- App Store: ekran görüntüleri 6,9" iPhone + iPhone Duo iç ekran + iPad (iPad'i desteklemiyorsan iPhone Duo iç ekranı yine düşün; Apple iç ekranı iPad gibi değerlendirir).
- Google Play: telefon + 7" + 10" + katlanabilir için ekran görüntüleri; "Large screen ready" kalite yönergeleri.
- İnceleme notu: demo hesabı ya da demo modu (Claude Code gibi dış bağımlılık olmadan çalışan örnek veri) her zaman hazır.
- Yaş derecelendirmesi, içerik derecelendirmesi anketleri, gizlilik politikası URL'si (kutluhangil.dev altında statik sayfa).

## B16. CLAUDE.md şablonu (repoya kopyala)

```markdown
# CLAUDE.md

## Proje
<uygulama adı>: <tek cümle>. Plan: ./kirakanit-plan.md (tek doğruluk kaynağı).

## Git kuralları (kalıcı, tüm projeler)
- Kontroller geçince commit ve push'u sormadan yap; zorla push yok.
- Branch AÇMA (git branch / git checkout -b yok). Mevcut branch'te çalış.
- Commit mesajına ya da herhangi bir dosyaya "Co-Authored-By: Claude" ya da başka bir Claude/AI imzası EKLEME.

## Çalışma biçimi
- Fazları kirakanit-plan.md'deki sırayla uygula. Bir faz bitmeden sonrakine geçme.
- Her faz sonunda: derle, testleri koş, kabul ölçütlerini tek tek işaretle, kısa özet yaz.
- Önce iOS ekranı, aynı faz içinde Android karşılığı.
- tokens.json ve strings dışında renk, boşluk ya da metin sabiti yazma.
- Üretilen dosyaları (Tokens.swift, Tokens.kt, .xcstrings, strings.xml) elle düzenleme; üreticiyi çalıştır.
- Belirsizlikte kirakanit-plan.md'deki "Açık sorular" bölümüne ekle ve en güvenli varsayımla devam et.

## Komutlar
- iOS: xcodebuild -scheme <App> -destination 'platform=iOS Simulator,name=iPhone Duo' test
- Android: ./gradlew :app:testDebugUnitTest :app:connectedDebugAndroidTest
- Token: npx tsx tools/gen-tokens.ts
- Supabase: supabase start / supabase db reset
```

## B17. Claude Code'a ilk istem

```
kirakanit-plan.md'yi baştan sona oku. Sonra docs/design-handoff içindeki tasarım paketini oku.
CLAUDE.md'deki git kurallarına uy.
Faz 0'ı uygula. Faz 0'ın kabul ölçütlerini tek tek işaretle ve bana GO / NO-GO raporu ver.
Faz 1'e ben "devam" demeden geçme.
```

## B18. Genel kaynaklar

- Apple: Liquid Glass tasarım yönergeleri (HIG), "Prepare your app for iPhone Duo" teknik konuşması, SwiftUI `glassEffect` belgeleri.
- Android: Compose Material 3 sürüm notları (1.5.0, Aralık 2026), Material 3 Adaptive, "Build adaptive apps" rehberi.
- Flutter Liquid Glass durumu: flutter/flutter #170310 numaralı konu ve Flutter Q2 2026 anket sonuçları.
- KVKK: 6698 sayılı Kanun, md. 6 (özel nitelikli veri) ve md. 9 (yurt dışına aktarım).
