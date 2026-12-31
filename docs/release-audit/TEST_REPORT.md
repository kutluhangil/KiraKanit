# KiraKanıt — Test Report & Real Device Test Plan

> **31 Aralık 2026, Maket sonrası durum.** Bu rapor yeniden tasarımdan önce yazıldı; ekran ve düğme adları eskidir. Güncel yayın adımları [`RELEASE_RUNBOOK.md`](RELEASE_RUNBOOK.md) içindedir.
> Düzeltme: rapordaki "Sign in with Apple entitlement tanımlı" ifadesi yanlıştı. `xcodegen` dosyayı her üretimde boşaltıyordu; yetki artık `project.yml` içinde ve imzalı arşivde doğrulandı.

- **Test Tarihi:** 31 Aralık 2026
- **Ortam:** macOS 26.3 (Apple Silicon), Xcode 27.3 (`27C47`), iOS Simülatör `iPhone Duo` (iOS 27.3), Node.js `v24.24.0`, Gradle / Temurin JDK 21.

---

## 1. Çalıştırılan Otomatik Testler ve Sonuçları

| Test Paketi | Komut | Sonuç | Detay |
|---|---|---|---|
| **Paylaşılan Bütünlük Vektörleri** | `node tools/validate-integrity.mjs` | **PASS** | 18/18 çapraz platform vektörü (4 medya SHA-256, 1 manifest, 3 saat farkı, 4 IP öneki, 3 Türkçe harf, 3 PDF dosya adı) |
| **Sunucu SQLite + Kilit + KVKK + HMAC + Magic Bytes** | `node apps/web/scripts/test-server-logic.mjs` | **PASS** | `db.ts` gerçek DDL çalıştırıldı; kilitli tutanak + 5 alt tablo mutasyon engeli, KVKK kademeli silme (`users` + `auth_otps`), HMAC imza/bozma, ID/dosya adı path traversal reddi |
| **Web Güvenlik Denetimi ve Derleme** | `cd apps/web && npm audit --omit=dev && npm run build` | **PASS** | `next@16.5.3` -> **0 vulnerabilities**, TypeScript + 14/14 rota üretimi başarılı |
| **Gerçek Next.js Standalone HTTP E2E Güvenlik Testleri** | `node apps/web/scripts/test-api-e2e.mjs` | **PASS (12/12)** | Gerçek Next.js 16.5.3 standalone sunucusuna karşı IDOR (`403`), alt-kayıt çakışması (`409`), SVG->JPEG magic-byte (`415`), path traversal (`400`), sahte `approved` engeli, HTTP `Range`/`206`, onay kilidi & tekrar engeli (`409`), kilitli dosya üzerine yazma engeli (`409`), `/logout` sonrası `401`, KVKK DB+`auth_otps`+disk silme |
| **Canlı Sunucu Duman & Güvenlik Kontrolü** | `curl` (`https://kirakanit.kutluhangil.dev`) | **PASS** | `/`, `/health`, `/gizlilik`, `/dogrula/demo`, `/onay/demo` -> `200`; `/onay/demo` güvenlik başlıkları (CSP, HSTS, `DENY`, `no-referrer`, `nosniff`, `no-store`, `noindex`); yetkisiz `/logout`/`/sync`/`/upload` -> `401`; traversal -> `400` |
| **iOS Core Paketi (`KiraKanitCore`)** | `swift test --package-path apps/ios/Packages/KiraKanitCore` | **PASS (3/3)** | 150 fotoğraflı Türkçe PDF: **3.89 MB (`4,083,335` bayt), 1.65 sn** (EXIF yön + aspect-fit + sarılı metin dahil) |
| **iOS Uygulama Birim Testleri (`KiraKanitTests`)** | `xcodebuild -scheme KiraKanit -destination 'platform=iOS Simulator,name=iPhone Duo' test` | **PASS (10/10)** | Demo sayımları, JSON kalıcılık, 54 fotoğraf SHA-256/manifest, hasar+OCR, çevrimdışı yükleme kuyruğu, kilitli sürüm + v2, çıkış hasar devri, PDF ekran okuyucu & StoreKit kuralı, Türkiye paketi + QR + hayalet kılavuz, bozuk JSON yedekleme + `deleteAllLocalData` + v2 dosya izolasyonu + `.uploading` kurtarma + eşzamanlı `clearAll` + e-posta doğrulama |
| **iOS Arayüz Testleri (`KiraKanitUITests`)** | `xcodebuild ... test` (`--ui-testing-demo`) | **PASS (1/1)** | Ana ekran, `7/9 alan çekildi`, Hasar & Sayaç, Çift Onay ve Kilit, Yeni Giriş Tutanağı akışları |
| **iOS Release Archive & Paket Doğrulaması** | `xcodebuild -configuration Release -destination 'generic/platform=iOS' -archivePath ... CODE_SIGNING_ALLOWED=NO archive` | **PASS** | `.xcarchive` üretildi (`KiraKanit.app` **8.9 MB**, `dSYM` **13 MB**, `PrivacyInfo.xcprivacy` 2.7 KB doğrulandı; `NSMicrophoneUsageDescription` + `ITSAppUsesNonExemptEncryption=false` + `CFBundleDevelopmentRegion=tr`) |
| **Android Çekirdek & Uygulama + R8 Release** | `cd apps/android && ./gradlew :core:integrity:test testDebugUnitTest assembleDebug assembleRelease` | **PASS (0 uyarı)** | `BUILD SUCCESSFUL` (Android Keystore AES-GCM token, Billing 7 `PendingPurchasesParams`, streaming upload, tablet Settings navigasyonu, `proguard-rules.pro` ile R8 Release APK) |

- **Başarısız Testler:** 0
- **Atlanan Testler:** 0

---

## 2. Simülatörde Doğrulananlar vs Fiziksel Cihaz Gerektirenler

### Simülatör / CI Ortamında Doğrulananlar
- SHA-256 parmak izi, manifest sıralaması, saat farkı, IP öneki, Türkçe harf dönüşümü, PDF üretimi (150 fotoğraf), bozuk JSON kurtarma, kilitli v1 -> v2 izolasyonu, kuyruk kurtarma, eşzamanlı silme güvenliği, navigasyon ve modal geçişleri, SQLite tetikleyicileri ve canlı API güvenlik başlıkları.

### Fiziksel Cihaz Test Planı (NOT VERIFIED — Yayın Öncesi Zorunlu)
1. **Gerçek Kamera & Video (iPhone):** Oda çekiminde canlı vizör -> fotoğraf çek -> canlı vizörün geri gelmesi; 60 sn sesli video çekimi (`NSCameraUsageDescription` + `NSMicrophoneUsageDescription` izinleri ve iznin reddedilip "Ayarları Aç" ile dönülmesi).
2. **Çıkış Hayalet Kılavuzu (%30):** Gerçek dikey (portrait) ve yatay fotoğrafların çıkışta %30 şeffaf üst üste hizalanması ve PDF'te dikey fotoğrafların 90° dönmeden doğru basılması.
3. **StoreKit 2 Sandbox:** App Store Connect'te tanımlı `dev.kutluhangil.kirakanit.report_pack` ürünüyle satın alma -> uygulamayı kapatıp açma (yetkinin korunması) -> "Satın alımları geri yükle" -> Sandbox iade (`revocationDate`) senaryosu.
4. **Sign in with Apple + Hesap Silme:** Gerçek Apple ID ("Hide My Email" dahil) ile giriş -> tutanak senkronizasyonu -> web `/onay/[token]` üzerinden canlı e-posta OTP ile onay -> uygulamadan "Sunucudan onay durumunu yenile" -> **Hesabı ve tüm kayıtları kalıcı olarak sil** (sunucu DB + medya + Apple `/auth/revoke` kontrolü).
5. **Kötü Ağ & Kesinti:** Uçak modunda fotoğraf çekme -> Wi-Fi/5G geçişi -> yükleme ortasında uygulamayı arka plana alma / telefon araması gelmesi -> Düşük Güç Modu -> cihaz kilitleme/açma -> temiz kurulumda eski Keychain oturumunun açılmaması.
6. **Erişilebilirlik & Karanlık Mod:** VoiceOver açıkken hasar dairesi ve karşılaştırma sürgüsü ayarlama, en büyük Dynamic Type boyutu, Karanlık/Aydınlık mod kontrastı.
7. **Instruments Profili:** Cold launch, Allocations/Leaks (20+ ekran geçişi ve 50+ fotoğraflı galeri scroll), Energy Log.
