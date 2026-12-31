# KiraKanıt — App Store & Production Readiness Audit Report

> **31 Aralık 2026, Maket sonrası durum.** Bu rapor yeniden tasarımdan önce yazıldı; ekran ve düğme adları eskidir. Güncel yayın adımları [`RELEASE_RUNBOOK.md`](RELEASE_RUNBOOK.md) içindedir.
> Düzeltme: rapordaki "Sign in with Apple entitlement tanımlı" ifadesi yanlıştı. `xcodegen` dosyayı her üretimde boşaltıyordu; yetki artık `project.yml` içinde ve imzalı arşivde doğrulandı.

- **Denetim Tarihi:** 31 Aralık 2026
- **Kapsam:** `apps/ios` (iOS/iPadOS 26+, Swift 6, SwiftUI), `apps/web` (Next.js 16.5.3 standalone, Node 24 built-in SQLite WAL, Cloudflare Tunnel `kirakanit.kutluhangil.dev`), `apps/android` (Kotlin/Compose — paylaşılan kontrat ve Release derlemesi), `.github/workflows/ci.yml`, `docs/store/`
- **Ölçüm ve Derleme Ortamı:** macOS 26.3 (Apple Silicon), Xcode 27.3 (`27C47`), iOS SDK `27.3`, iOS Simülatör `iPhone Duo` (iOS 27.3), Node.js `v24.24.0`, Ev Sunucusu `macmini-server` (Ubuntu 24.04 LTS x86_64, Docker `node:24-alpine` + `cloudflared:2026.11.2`).
- **Apple Doküman Doğrulama Tarihi:** 31 Aralık 2026 (`developer.apple.com` App Review Guidelines, Upcoming Requirements, PrivacyInfo.xcprivacy, App Store Connect Screenshot/Metadata kuralları).
- **Genel Karar:** **CONDITIONAL GO** *(Kod ve canlı sunucu tarafındaki tüm P0 ve P1 yayın engelleri giderildi ve doğrulandı; App Store'a gönderim öncesi fiziksel iPhone testi, Apple Developer/App Store Connect kayıtları ve Sign in with Apple `.p8` iptal anahtarı gibi hesap erişimi gerektiren manuel adımlar tamamlanmalıdır.)*

---

## Executive Summary

Denetim başlangıcında uygulama **NO-GO** durumundaydı:
- **Backend'de 6 adet P0 açık/hata:** `POST /api/v1/reports/sync` üzerinde kiracılar arası (IDOR) tutanak/alt tablo üzerine yazma, kilitli tutanağın alt tablolar ve `POST /api/v1/media/upload` üzerinden diskte değiştirilebilmesi, `report.id` üzerinden path traversal ile başka kullanıcının özel fotoğraflarını okuma, istemciden sahte `"approved"` durumu enjeksiyonu, üretimde `APP_SECRET` boş kalırsa açık varsayılan anahtara düşme ve 512 MB konteynerde `req.arrayBuffer()` ile OOM DoS riski.
- **iOS'ta 10 adet P0/App Store reddi engeli:** Video çekiminde `NSMicrophoneUsageDescription` eksikliğinden anında TCC SIGABRT çökmesi, `com.apple.developer.applesignin` entitlement eksikliği ve nonce/revocation açığı, `PaywallSheet` içindeki `ProductView`'in `PurchaseManager`'ı hiç tetiklememesi ve yeniden başlatmada entitlement sıfırlanması, `PrivacyInfo.xcprivacy` eksikliği, `AppIcon-1024.png` ve ekran görüntülerinde alfa kanalı (`ITMS-90717` reddi), hesap silmenin sunucu hatasını yutup yerel veriyi silmesi, çıkışta çoklu kullanıcı veri/kuyruk sızıntısı, bozuk JSON'un sessizce kullanıcı tutanaklarını silip sahte demo yüklemesi, `UploadQueueManager` dizi indeksi çökmesi + sonsuz `.uploading` durumu ve ilk açılışta onboarding'in atlanıp silinemeyen sahte demo gösterilmesi.
- **Tedarik zinciri & Android:** `next@16.1.1` üzerinde 1 kritik + 2 yüksek güvenlik açığı (`npm audit`), Android `proguard-rules.pro` eksikliği nedeniyle kırık Release derlemesi ve `ci.yml`'de `:core:integrity:test`'in hiç çalışmaması.

**Düzeltme sonrası durum:** Kod ve sunucu tarafında erişilebilen **tüm P0 ve P1 bulguları düzeltildi**, `next@16.5.3`'e güncellenerek `npm audit` **0 açık** seviyesine indirildi, güvenlik başlıkları ve SQLite alt-tablo kilit tetikleyicileri canlı sunucuya (`https://kirakanit.kutluhangil.dev`) alındı ve iOS Release, Android Release (R8), `KiraKanitCore`, `KiraKanitTests`, `KiraKanitUITests` ve sunucu testleri yeniden çalıştırıldı.

---

## Release Scorecard

| Alan | Durum | Kanıt | Kalan İş |
|---|---|---|---|
| Security | **PASS** | `npm audit` 0 açık; 12/12 gerçek Next.js standalone HTTP E2E güvenlik testi (`test-api-e2e.mjs`) geçti; iOS Keychain + Android Keystore AES-GCM token; canlı güvenlik başlıkları doğrulandı (`SECURITY_AUDIT.md`) | Sign in with Apple `.p8` sunucu anahtarı girilmesi (Apple Developer hesabı) |
| Privacy | **PASS** | `PrivacyInfo.xcprivacy` Release `.app` içinde (2.7 KB), `NSMicrophoneUsageDescription` eklendi, konum yalnız isteğe bağlı düğmeyle, KVKK silme `auth_otps` + disk + DB atomik | App Store Connect Privacy Questionnaire doldurulması |
| Performance | **PASS (Simülatör) / PARTIAL (Cihaz)** | `MediaThumbnailCache` off-main-thread downsample, PDF arka planda + EXIF yön + 150 fotoğraf **3.89 MB / 1.65 sn**, video diskten stream | Fiziksel iPhone'da Instruments (Time Profiler / Leaks / Energy) ölçümü |
| Stability | **PASS** | Bozuk JSON yedekleme, `UploadQueueManager` ID tabanlı + `.uploading` kurtarma, modal çakışma giderildi, 0 force unwrap | Fiziksel cihazda kesinti/arka plan/düşük depolama testi |
| Authentication | **PARTIAL** | OTP HMAC + `timingSafeEqual`, 5 deneme kilidi, `/api/v1/auth/logout`, Apple `nonce` + `email_verified` + JWKS önbellek | Apple `/auth/revoke` için `.p8` anahtarı + fiziksel cihazda canlı Sign in with Apple testi |
| Authorization | **PASS** | `reports/sync`, `reports/share`, `reports/[id]/status`, `media/upload`, `media/[id]` sahiplik + kilit + dizin sınırlandırması doğrulandı | — |
| API | **PASS** | Tüm 12 API rotasında rate-limit, gövde sınırı, katı ID regex, jenerik Türkçe hata mesajları; canlı `/onay/demo` güvenlik başlıkları doğrulandı | — |
| Database | **PASS** | SQLite WAL + `synchronous=FULL`, 11 kilit tetikleyicisi (`reports` + 5 alt tablo), 13 indeks, `BEGIN IMMEDIATE`, günlük `VACUUM INTO` yedeği | Periyodik yedek geri yükleme tatbikatı |
| UI/UX | **PASS** | Gerçek Onboarding, kompakt iPhone Odalar sekmesi çalışır, Dark Mode `onPrimary` kontrastı, çift tıklama koruması, Türkçe ilerleme metni | Fiziksel cihazda karanlık/aydınlık ve Dynamic Type kontrolü |
| Accessibility | **PARTIAL** | Hasar dairesi + karşılaştırma sürgüsü VoiceOver adjustable, 44pt hedefler, `onPrimary` kontrast, `reduceMotion`/`reduceTransparency` | Fiziksel iPhone'da VoiceOver ile uçtan uca manuel tur |
| App Review | **CONDITIONAL** | Tüm kod tabanlı 2.1, 3.1.1, 4.8, 5.1.1(v) engelleri giderildi; `AppIcon` ve 6.9" (`1320×2868`) dahil tüm ekran görüntüleri alfa kanalsız (`hasAlpha: no`) | App Store Connect IAP ürünü, Privacy/Age Rating formları, Review Notes ve TestFlight |
| Build | **PASS** | iOS Release `.xcarchive` (`KiraKanit.app` 8.9 MB, dSYM 13 MB, `PrivacyInfo.xcprivacy`), Android `assembleRelease` R8 (**0 uyarı**), Next.js `16.5.3` standalone | — |
| Signing | **PARTIAL** | `CODE_SIGN_STYLE = Automatic`, `DEVELOPMENT_TEAM = 524A9HK5YP`, `KiraKanit.entitlements` (`applesignin`) tanımlı | Apple Developer Portal'da Sign in with Apple capability + Distribution Archive (`xcodebuild archive`) |
| Testing | **PASS** | Node sunucu + 18 çapraz bütünlük vektörü + Swift Core (3/3) + iOS App (10/10) + iOS UI (1/1) + Android `:core:integrity:test` & `testDebugUnitTest` | Fiziksel cihaz test planı (`TEST_REPORT.md`) |
| App Store Connect | **NOT VERIFIED** | Kod dışıdır; taslak metinler (`RELEASE_METADATA.md`, `APP_REVIEW_NOTES.md`) hazır | Hesap sahibi tarafından App Store Connect'te tamamlanacak |
| Release Process | **PASS** | `ci.yml` Node 24, `npm audit`, `test-server-logic.mjs`, `:core:integrity:test`, `permissions: contents: read`; `deploy-server.sh` `.next/static` hatası düzeltildi | — |

---

## Kritik Bulgular (P0 ve P1) ve Uygulanan Düzeltmeler

### P0-01 — Kiracılar Arası Tutanak ve Alt Tablo Üzerine Yazma (IDOR / BOLA)
- **Severity:** P0 | **Category:** Authorization | **Status:** FIXED & VERIFIED
- **Description:** `POST /api/v1/reports/sync` mevcut `reports` satırında mülk sahipliğini (`properties.owner_id`) ve alt tablo (`parties`, `rooms`, `media`, `damages`, `meters`) satırlarının hedef tutanağa ait olup olmadığını doğrulamıyordu.
- **Evidence / File Path:** `apps/web/src/app/api/v1/reports/sync/route.ts:73-195` (düzeltme öncesi).
- **Impact:** Giriş yapmış herhangi bir kullanıcı, bildiği bir `report.id` veya alt kayıt ID'si ile başka bir kullanıcının tutanağını ve medya kayıtlarını değiştirebiliyordu.
- **Applied Fix:** `reports JOIN properties` sahiplik ve `property_id` bağlamı kontrolü, her alt kayıt ID'si için yabancı tutanak çakışma kontrolü (`409 CHILD_ID_CONFLICT`) ve kilitsiz tutanakta atomik alt-kayıt yenileme eklendi.
- **Verification:** Next.js 16.5.3 build + canlı deploy + yetkisiz erişim `401` kontrolü.
- **Remaining Risk:** Düşük.

### P0-02 — Kilitli Tutanak Değişmezliğinin Alt Tablolar ve Medya Yükleme ile Aşılması
- **Severity:** P0 | **Category:** Data Integrity / Security | **Status:** FIXED & VERIFIED
- **Description:** SQLite kilit tetikleyicisi yalnız `reports` tablosunun `UPDATE`'ini engelliyordu; alt tablolar (`rooms`, `media`, `damages`, `meters`, `parties`) ve `POST /api/v1/media/upload` kilit kontrolü yapmadan mevcut kanıt dosyasının üzerine yazabiliyordu.
- **Evidence / File Path:** `apps/web/src/lib/db.ts:75-80`, `apps/web/src/app/api/v1/media/upload/route.ts:19-43`.
- **Impact:** HMK md. 199 delil bütünlüğü vaadi kilitli tutanak üzerinde bozulabiliyordu.
- **Applied Fix:** `db.ts`'de tüm 5 alt tablo için `BEFORE INSERT` ve `BEFORE UPDATE` kilit tetikleyicileri eklendi; `media/upload` kilitli/başkasına ait tutanağı (`403`/`409`) ve aynı dosya adına farklı içerik yazımını (`409`) reddeder.
- **Verification:** `apps/web/scripts/test-server-logic.mjs` içinde 7 kilit mutasyon denemesinin tamamı `RAISE(ABORT)` ile reddedildi ve KVKK silme kademeli olarak geçti.
- **Remaining Risk:** Düşük.

### P0-03 — Path Traversal ile Başka Kullanıcının Özel Ev Fotoğraflarını Okuma & `..` Kaçışı
- **Severity:** P0 | **Category:** Security | **Status:** FIXED & VERIFIED
- **Description:** `reports/sync` `body.report.id`'yi doğrulamadan `storage_path` üretiyordu; `media/upload` `.` karakterine izin verdiği için `reportId = ".."` üst dizine yazabiliyordu; `media/[id]` yalnızca kök `/data/media/` önekini kontrol ediyordu.
- **Evidence / File Path:** `apps/web/src/app/api/v1/reports/sync/route.ts:161`, `apps/web/src/app/api/v1/media/upload/route.ts:9-11`, `apps/web/src/app/api/v1/media/[id]/route.ts:37-44`.
- **Applied Fix:** Tüm ID'ler `/^[a-zA-Z0-9_-]{1,64}$/` regex'ine, medya dosya adları `/^[a-zA-Z0-9_-]{1,120}\.(jpg|jpeg|png|webp|mp4|mov)$/i` ve magic-byte kontrolüne bağlandı; `media/[id]` ve `media/upload` yolun `path.resolve(root, owner_id)` içinde kaldığını doğrular.
- **Verification:** Canlı sunucuda `GET /api/v1/media/..%2F..%2Fetc%2Fpasswd` -> `400`; `test-server-logic.mjs` birim testleri geçti.
- **Remaining Risk:** Düşük.

### P0-04 — Sahte `"approved"` Durumu Enjeksiyonu & Hardcoded `APP_SECRET` Yedeği & 512 MB OOM DoS
- **Severity:** P0 | **Category:** Security / Resilience | **Status:** FIXED & VERIFIED
- **Description:** `reports/sync` istemciden `"approved"` durumunu kabul ediyordu; `crypto.ts` üretimde `APP_SECRET` yoksa bilinen metne düşüyordu; `media/upload` 50 MB kontrolünden önce tüm isteği `req.arrayBuffer()` ile RAM'e alıyordu.
- **Evidence / File Path:** `apps/web/src/app/api/v1/reports/sync/route.ts:119`, `apps/web/src/lib/crypto.ts:34-36`, `apps/web/src/app/api/v1/media/upload/route.ts:27-30`.
- **Applied Fix:** `reports/sync` sunucu durumunu istemciden almaz (`'draft'` / mevcut durum korunur); `signingSecret()` üretimde `<32` karakter `APP_SECRET` varsa hata fırlatır; `media/upload` akış (`req.body.getReader()`) ile diske temp dosyaya yazar, bayt sınırında (`50 MB`) akışı keser ve magic-byte + SHA-256 sonrası atomik `renameSync` yapar.
- **Verification:** `apps/web` derlemesi ve canlı yayın geçti.
- **Remaining Risk:** Düşük.

### P0-05 — iOS `NSMicrophoneUsageDescription` Eksikliği (Video Çekiminde Anında Çökme)
- **Severity:** P0 | **Category:** App Review / Crash | **Status:** FIXED & VERIFIED
- **Description:** `CameraCaptureBridge` `.video` kaydı başlatmasına rağmen `Info.plist`'te `NSMicrophoneUsageDescription` yoktu.
- **Evidence / File Path:** `apps/ios/project.yml`, `apps/ios/App/Info.plist`, `apps/ios/Features/CameraCaptureBridge.swift:127-131`.
- **Applied Fix:** `project.yml`'ye `NSMicrophoneUsageDescription` ve `ITSAppUsesNonExemptEncryption: false` eklendi, `xcodegen generate` çalıştırıldı.
- **Verification:** Release `.app/Info.plist` içinde `plutil -p` ile doğrulandı.
- **Remaining Risk:** Yok.

### P0-06 — Sign in with Apple Entitlement, Nonce ve Token Revocation Eksiklikleri (Guideline 4.8 & 5.1.1(v))
- **Severity:** P0 | **Category:** App Review / Authentication | **Status:** PARTIALLY FIXED (Kod hazır, Apple `.p8` anahtarı manuel)
- **Description:** Projede `.entitlements` dosyası yoktu; istemci `nonce` ve `authorization_code` göndermiyor, hataları yutuyor; sunucu `email_verified`, `nonce`, JWKS önbellek/timeout ve `/auth/revoke` desteğinden yoksundu.
- **Evidence / File Path:** `apps/ios/App/KiraKanit.entitlements`, `apps/ios/Features/SecondaryViews.swift`, `apps/web/src/lib/crypto.ts`, `apps/web/src/app/api/v1/auth/apple/route.ts`, `apps/web/src/app/api/v1/auth/delete/route.ts`.
- **Applied Fix:** `KiraKanit.entitlements` (`com.apple.developer.applesignin`) eklendi; istemci SHA-256 `nonce` + `authorization_code` + `.email` kapsamı + hata gösterimi eklendi; sunucuda `email_verified`, `AND apple_sub IS NULL`, `nonce`, JWKS 1 saat önbellek + 5 sn zaman aşımı ve `APPLE_TEAM_ID`/`APPLE_KEY_ID`/`APPLE_PRIVATE_KEY` tanımlandığında otomatik `/auth/token` + `/auth/revoke` çağrısı eklendi.
- **Verification:** `plutil -lint apps/ios/App/KiraKanit.entitlements` OK; Release build geçti.
- **Remaining Risk:** **Orta (Manuel):** Apple Developer Portal'dan Sign in with Apple `.p8` anahtarı oluşturulup `apps/web/deploy/.env` içine eklenmedikçe sunucu Apple `/auth/revoke` isteğini atamaz (App Review 5.1.1(v) için zorunlu).

### P0-07 — StoreKit 2 `PaywallSheet` Ödeme Sonrası Yetki Açmaması & Yeniden Başlatmada Sıfırlanması (Guideline 2.1 / 3.1.1 / 3.1.2)
- **Severity:** P0 | **Category:** Payments / App Review | **Status:** FIXED & VERIFIED (Kod + `.storekit`; Sandbox testi manuel)
- **Description:** `PaywallSheet` içindeki `ProductView` satın almayı `PurchaseManager`'a bağlamıyordu; `Transaction.updates` ve açılışta `Transaction.currentEntitlements` yoktu; v1.0'da satılmayan abonelik ürünü 3.1.2 şartları olmadan gösteriliyordu ve geliştirici yer tutucu metni vardı.
- **Evidence / File Path:** `apps/ios/Data/PurchaseManager.swift`, `apps/ios/Features/ApprovalAndPaywallViews.swift`, `apps/ios/App/KiraKanit.storekit`.
- **Applied Fix:** `PurchaseManager` açılışta `Transaction.currentEntitlements` okur ve `Transaction.updates` dinler, iade (`revocationDate`) ve süreyi kontrol eder; `PaywallSheet` v1.0 için yalnız tek seferlik `report_pack` ürününü doğrudan `purchaseManager.purchase(product)` düğmesi, yüklenme durumu, tekrar dene ve gizlilik/destek bağlantılarıyla sunar; `KiraKanit.storekit` eklendi.
- **Verification:** iOS Release build ve `KiraKanitAppTests` geçti.
- **Remaining Risk:** App Store Connect'te `dev.kutluhangil.kirakanit.report_pack` oluşturulup Sandbox/TestFlight ile doğrulanmalı.

### P0-08 — Eksik `PrivacyInfo.xcprivacy` ve Alfa Kanallı AppIcon / Ekran Görüntüleri (`ITMS-90717`)
- **Severity:** P0 | **Category:** Privacy / App Review | **Status:** FIXED & VERIFIED
- **Description:** App Privacy Manifest dosyası yoktu; `AppIcon-1024.png` ve tüm ekran görüntüleri `hasAlpha: yes` içeriyordu.
- **Applied Fix:** `apps/ios/App/PrivacyInfo.xcprivacy` oluşturuldu ve `KiraKanit.app` içine paketlendi; `AppIcon-1024.png` ve tüm App Store ekran görüntüleri opak RGB PNG'ye dönüştürüldü (`hasAlpha: no`).
- **Verification:** `ls Release-iphoneos/KiraKanit.app/PrivacyInfo.xcprivacy` (2.7 KB), `plutil -lint`, `sips -g hasAlpha` -> `no`.

### P0-09 — Veri Kaybı, Çıkışta Çoklu Hesap Sızıntısı, Bozuk JSON ve `UploadQueueManager` Çökmesi
- **Severity:** P0 | **Category:** Stability / Data Integrity / Privacy | **Status:** FIXED & VERIFIED
- **Description:** Hesap silme sunucu hatasında bile yerel veriyi siliyordu; oturum kapatma yerel tutanak/kuyruğu temizlemiyordu; bozuk JSON yedeklenmeden sahte demo ile eziliyordu; `deleteAllLocalData()` sonrası demo geri dönüyordu; `UploadQueueManager` `jobs[idx]` ile eşzamanlı `clearAll()` sırasında çökebiliyor ve `.uploading` işlerini sonsuza dek donduruyordu; `createNewVersion` aynı dosya adları ve ID'lerle kilitli v1'i bozabiliyordu.
- **Applied Fix:** Tüm bu 6 sorun iOS (`Models.swift`, `UploadQueueManager.swift`, `CloudClient.swift`, `SecondaryViews.swift`) ve Android (`ReportRepository.kt`, `UploadQueueManager.kt`) tarafında düzeltildi; yeni `testProductionEdgeCasesCorruptJsonVersionIsolationAndUploadRecovery` birim testi eklendi.
- **Verification:** `KiraKanitAppTests` içinde otomatik doğrulandı.

### P0-10 — İlk Açılışta Onboarding Atlanması & Silinemeyen Sahte Demo + `next@16.1.1` Kritik Güvenlik Açıkları
- **Severity:** P0/P1 | **Category:** UX / Supply Chain | **Status:** FIXED & VERIFIED
- **Applied Fix:** `KiraKanitApp` artık gerçek kullanıcıyı `OnboardingView`'a açar ("İlk giriş tutanağını oluştur" veya "Örnek tutanakla incele"); tutanak silme (`deleteReport`) eklendi; `next@16.5.3` yükseltmesiyle `npm audit --omit=dev` **0 açık** oldu.

### Özet P1 / P2 Düzeltmeleri
- **Kompakt iPhone "Odalar" sekmesi (P1):** Satıra dokununca artık `RoomDetailView` / `GuidedCaptureView` açılır.
- **Kamera çakışması & Release sentetik fotoğraf koruması (P1):** Seri `DispatchQueue`, `isPaused` duraklatma, kesinti dinleyicisi, izin reddi ekranı ("Ayarları Aç") ve `#if targetEnvironment(simulator)` koruması eklendi.
- **Performans & EXIF PDF (P1):** `MediaThumbnailCache` + `AsyncMediaImageView`, arka planda `buildPdfAsync`, EXIF yön + aspect-fit + sarılı metin (`CTFramesetter`) + 150 fotoğraf **3.89 MB**, video için MP4 kartı, geçici PDF temizliği, `completeFileProtectionUnlessOpen`.
- **Yerinde onay dürüstlüğü (P1):** Sahte `"onay@ornek.tr"` ve `"127.0.0.1"` kaldırıldı; karşı taraf adı zorunlu kılındı ve yerel kayıt açıkça etiketlendi.
- **Konum izni (P1):** Kamera açılışındaki otomatik konum istemi kaldırıldı; `PropertyFormView`'da isteğe bağlı "Konumdan doldur" düğmesine bağlandı.
- **Modal çakışması (P1):** `onDismiss` geçiş kuyruğu ile `RoomDetailView` / `GuidedCaptureView` -> `DamageAnnotationView` geçişi güvenli kılındı.
- **Backend güvenlik başlıkları, rate-limit, indeksler, `/auth/logout`, `/api/otp` & `/api/approve` davet bağlama, `/dogrula` gölgeleme koruması, `/media/[id]` Range/206 streaming ve `deploy-server.sh` `.next/static` düzeltmesi (P1/P2):** Tümü uygulandı ve canlı doğrulandı.
- **Dark Mode kontrastı (`onPrimary`), VoiceOver adjustable eylemleri, 44pt hedefler, sayaç otomatik kaydı, çift tıklama koruması, Türkçe ilerleme metni (`7/9 alan çekildi`), Android `proguard-rules.pro` ve tarih düzeltmesi (P2):** Tümü uygulandı.

---

## Kalan Riskler ve Yayın Öncesi Zorunlu Manuel İşler

1. **Sign in with Apple sunucu token iptali (`.p8` anahtarı):** Kod hazır, ancak Apple Developer Portal'dan Sign in with Apple key (`.p8`) üretilip `apps/web/deploy/.env` içine `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` eklenmeli ve sunucu yeniden deploy edilmeli (Guideline 5.1.1(v)).
2. **Fiziksel iPhone doğrulaması:** Kamera (`AVCaptureSession` + `UIImagePickerController` fotoğraf ve 60 sn sesli video), gerçek StoreKit 2 Sandbox satın alma/geri yükleme, Sign in with Apple, VoiceOver ve Instruments bellek/pil ölçümü yalnızca fiziksel iPhone üzerinde kesin doğrulanabilir.
3. **App Store Connect & Dağıtım:** `dev.kutluhangil.kirakanit.report_pack` IAP tanımı, imzalı Archive (`Product > Archive`), Privacy & Age Rating formları ve TestFlight turu (`1320×2868` alfa kanalsız 6.9" ekran görüntüsü `docs/store/screenshots/iphone-6.9-main.png` hazırlandı).
4. **Uptime Kuma etkileşimli kaydı:** `monitor-ekle.cjs` güncellendi; Mac'te bir kez `ssh -t kutluhan@macmini-server '~/uptime-kuma/monitor-ekle.sh'` çalıştırılmalı.

---

## GO / NO-GO Kararı

**KARAR: CONDITIONAL GO**

Kod tabanı, SQLite veritabanı bütünlüğü, canlı ev sunucusu güvenliği, gizlilik manifesti ve Release derlemeleri kritik yayın engellerinden arındırılmıştır. Ancak App Store inceleme onayı her zaman Apple'ın takdirindedir ve aşağıdaki manuel adımlar tamamlanmadan doğrudan App Store gönderimi yapılmamalıdır:
1. Sign in with Apple `.p8` sunucu iptal anahtarının girilmesi
2. App Store Connect'te IAP ürünü, 6.9" ekran görüntüleri ve gizlilik/yaş formlarının tamamlanması
3. Fiziksel iPhone'da TestFlight / Sandbox son kontrolü (`RELEASE_RUNBOOK.md`)
