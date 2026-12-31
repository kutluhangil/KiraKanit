# KiraKanıt — Apple App Store Readiness Checklist

> **31 Aralık 2026, Maket sonrası durum.** Bu rapor yeniden tasarımdan önce yazıldı; ekran ve düğme adları eskidir. Güncel yayın adımları [`RELEASE_RUNBOOK.md`](RELEASE_RUNBOOK.md) içindedir.
> Düzeltme: rapordaki "Sign in with Apple entitlement tanımlı" ifadesi yanlıştı. `xcodegen` dosyayı her üretimde boşaltıyordu; yetki artık `project.yml` içinde ve imzalı arşivde doğrulandı.

- **Resmi Apple Doküman Kontrol Tarihi:** 31 Aralık 2026
- **Kontrol Edilen Kaynaklar:** `developer.apple.com/app-store/review/guidelines/`, `developer.apple.com/support/upcoming-requirements/`, `developer.apple.com/documentation/bundleresources/privacy_manifest_files/`, `developer.apple.com/help/app-store-connect/`

## 1. Build, SDK ve Platform Gereklilikleri
- [x] **Minimum Xcode / SDK kuralı (28 Nisan 2026 yürürlükte):** Xcode 26+ ve iOS 26 SDK zorunluluğu — proje **Xcode 27.3 / iOS 27.3 SDK** ile derlenmektedir.
- [x] **Deployment Target:** `IPHONEOS_DEPLOYMENT_TARGET = 26.0` (iOS 26 Liquid Glass API'leri ile uyumlu).
- [x] **Release yapılandırması:** `SWIFT_OPTIMIZATION_LEVEL = -O`, `ENABLE_TESTABILITY = NO`, `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym`, `SWIFT_STRICT_CONCURRENCY = complete`, Release build **BUILD SUCCEEDED**.
- [x] **İhracat uyumluluğu:** `ITSAppUsesNonExemptEncryption = false` (yalnız standart HTTPS/TLS ve bütünlük amaçlı SHA-256 kullanılır) `Info.plist` içine eklendi.
- [x] **Dil yapılandırması:** `CFBundleDevelopmentRegion = tr` olarak ayarlandı (uygulama arayüzü ile tutarlı).
- [ ] **İmzalı Dağıtım Arşivi (`Product > Archive`):** Apple Distribution sertifikası ve Sign in with Apple provisioning profili ile Xcode'da oluşturulmalı.

## 2. App Review Guidelines
- [x] **2.1 App Completeness:** İlk açılışta gerçek Onboarding ("İlk giriş tutanağını oluştur" / "Örnek tutanakla incele"), çalışan Odalar sekmesi, geliştirici yer tutucu metinleri temizlendi, çalışan canlı backend (`https://kirakanit.kutluhangil.dev`).
- [x] **2.3 Accurate Metadata:** Kısa açıklamalar sınır içinde, hukuki sınır açıkça beyan ediliyor (noter / 5070 e-imza değildir), v1.0'da satılmayan abonelik paywall'dan kaldırıldı.
- [x] **3.1.1 In-App Purchase:** Dijital özellik paketi (`dev.kutluhangil.kirakanit.report_pack`, Non-Consumable) StoreKit 2 ile uygulanıyor; `Transaction.updates`, açılışta `Transaction.currentEntitlements`, iade kontrolü ve "Satın alımları geri yükle" aktif.
- [ ] **3.1.1 App Store Connect IAP Kurulumu:** `dev.kutluhangil.kirakanit.report_pack` ürünü App Store Connect'te oluşturulup TL fiyatı belirlenmeli ve Sandbox'ta test edilmeli.
- [x] **4.8 Sign in with Apple (İstemci + Entitlement):** `KiraKanit.entitlements` içinde `com.apple.developer.applesignin` tanımlı; kriptografik `nonce` + `authorization_code` + yalnız `.email` kapsamı + hata bildirimi eklendi.
- [ ] **5.1.1(v) Sign in with Apple Token Revocation (Sunucu `.p8`):** Kod hazır (`apps/web/src/lib/crypto.ts`), ancak Apple Developer Portal'dan `.p8` anahtarı üretilip sunucu `.env`'ine girilmeli.
- [x] **5.1.1(v) Uygulama İçi Hesap Silme:** **Ayarlar > Hesabı ve tüm kayıtları kalıcı olarak sil** onay diyaloglu, önce sunucu DB (`users` + `auth_otps` + kademeli tüm tablolar) ve disk medyasını siler; sunucu silme başarısız olursa yerel veriyi silip bulutu sahipsiz bırakmaz.
- [x] **5.1.1(iv) Konum İzni:** Otomatik kamera açılışı konum istemi kaldırıldı; yalnızca kullanıcı mülk formunda "Konumdan doldur" düğmesine basarsa istenir ve reddedilse bile uygulama tam çalışır.
- [x] **5.1.1 İzin Açıklamaları (`Info.plist`):** `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription` tamamı açık Türkçe metinle tanımlı.

## 3. Privacy Manifest, İkon ve Görseller
- [x] **`PrivacyInfo.xcprivacy`:** Mevcut, `plutil -lint` OK, Release `KiraKanit.app` paketinde doğrulanmış (`2.7 KB`), `NSPrivacyTracking = false`, `UserDefaults (CA92.1)` ve `FileTimestamp (C617.1)` beyanlı.
- [x] **AppIcon (`ITMS-90717`):** `1024×1024`, alfa kanalsız (`hasAlpha: no`) opak RGB PNG doğrulandı.
- [x] **Gizlilik ve Destek Bağlantıları:** Uygulama içi `https://kirakanit.kutluhangil.dev/gizlilik` (HTTPS 200) ve `mailto:destek@kutluhangil.dev` mevcut.
- [x] **6.9" App Store Ekran Görüntüsü:** `docs/store/screenshots/iphone-6.9-main.png` (`1320×2868`, `hasAlpha: no`, iPhone 18 Pro Max) oluşturuldu ve `Mobile Applications/KiraKanit/Gorseller/` klasörüne kopyalandı (isteğe bağlı olarak 2–4 ek akış ekranı eklenebilir).

## 4. App Store Connect ve Fiziksel Cihaz
- [ ] Paid Applications Agreement, vergi ve banka bilgileri kontrolü
- [ ] App Store Privacy Labels ve Age Rating anketi
- [ ] Fiziksel iPhone'da TestFlight Internal + Sandbox satın alma + kamera/video + VoiceOver doğrulaması
