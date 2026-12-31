# KiraKanıt — App Store & Production Release Runbook

Her adımın **hangi makinede** veya **hangi portalda** çalışacağı açıkça belirtilmiştir.

---

## Adım 1 — Sign in with Apple Sunucu İptal Anahtarı (`.p8`) Kurulumu (Zorunlu — Guideline 5.1.1(v))
- **Nerede:** Apple Developer Portal (`developer.apple.com`) -> Mac -> `macmini-server`
- **Ön koşul:** Apple Developer Program (`Team ID: 524A9HK5YP`) erişimi.
- **Ne yapılacak:**
  1. Apple Developer Portal > **Identifiers** > `dev.kutluhangil.kirakanit` içinde **Sign in with Apple** capability'sini etkinleştirin.
  2. **Keys** > `+` > **Sign in with Apple** işaretleyip yeni bir key oluşturun, `Key ID`'yi not alın ve `.p8` dosyasını bir kez indirip güvenli anahtar klasörüne (`/Users/kutluhangil/Downloads/Mobile Applications/KiraKanit/Anahtarlar/`, `chmod 600`) kaydedin.
  3. **Mac terminalinde** `/Volumes/ProjectClaude/KiraKanit/apps/web/deploy/.env` dosyasına şu 3 değişkeni ekleyin (değerleri terminale/sohbete yazdırmadan):
     - `APPLE_TEAM_ID=524A9HK5YP`
     - `APPLE_KEY_ID=<Key_ID>`
     - `APPLE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----"`
  4. **Mac terminalinde** sunucuyu yeniden yayınlayın:
     ```zsh
     /Volumes/ProjectClaude/KiraKanit/apps/web/scripts/deploy-server.sh
     ```
- **Başarı kriteri:** `live: https://kirakanit.kutluhangil.dev/health` çıktısı ve `apps/web/deploy/.env` yedeğinin `/srv/data/backups/kirakanit/server-app-secret.env` ile eşleşmesi.
- **Manuel işlem:** Evet (Apple Developer Portal).

## Adım 2 — Uptime Kuma Canlı Sağlık İzlemesini Tamamlama
- **Nerede:** Mac terminalinden sunucuya etkileşimli SSH (`monitor-ekle.cjs` listesi zaten eklendi)
- **Komut (Mac):**
  ```zsh
  ssh -t kutluhan@macmini-server '~/uptime-kuma/monitor-ekle.sh'
  ```
- **Başarı kriteri:** `Site: 1 eklendi` çıktısı ve Kuma panelinde `https://kirakanit.kutluhangil.dev/health` yeşil `200 OK`.
- **Manuel işlem:** Evet (Kuma parolası etkileşimli girilir).

## Adım 3 — App Store Connect Ürün, Gizlilik ve Metadata Kurulumu
- **Nerede:** `appstoreconnect.apple.com`
- **Ne yapılacak:**
  1. Yeni uygulama oluşturun: Bundle ID `dev.kutluhangil.kirakanit`, Birincil Dil **Türkçe**, SKU ör. `KIRAKANIT-IOS-001`.
  2. **Monetization > In-App Purchases** altında `dev.kutluhangil.kirakanit.report_pack` (Non-Consumable) ürününü oluşturun, Türkçe adını/açıklamasını ve TL fiyat kademesini belirleyin.
  3. **App Privacy** formunu `docs/release-audit/PRIVACY_DATA_INVENTORY.md` tablosuna göre birebir doldurun.
  4. **Age Rating** anketini doldurun (4+ beklenir — şiddet, kumar, kullanıcılar arası açık akış yok).
  5. **App Information & Version Metadata** alanlarını `docs/release-audit/RELEASE_METADATA.md` ve `docs/release-audit/APP_REVIEW_NOTES.md` metinleriyle doldurun.
  6. **6.9" iPhone ekran görüntüleri (`1320×2868` veya `1290×2796`, alfa kanalsız RGB)** yükleyin.
- **Başarı kriteri:** App Store Connect sürüm sayfasında eksik alan uyarısı kalmaması.
- **Manuel işlem:** Evet.

## Adım 4 — İmzalı Release Archive ve TestFlight Yüklemesi
- **Nerede:** Mac (Xcode 27.3)
- **Ne yapılacak:**
  1. `/Volumes/ProjectClaude/KiraKanit/apps/ios/KiraKanit.xcodeproj` projesini Xcode'da açın.
  2. **Signing & Capabilities** sekmesinde Team `524A9HK5YP`, Automatic Signing ve **Sign in with Apple** capability'sinin hatasız çözüldüğünü doğrulayın.
  3. Hedefi **Any iOS Device (arm64)** seçip **Product > Archive** çalıştırın.
  4. **Organizer > Validate App** adımının 0 hata ile geçtiğini doğrulayıp **Distribute App > TestFlight & App Store** ile yükleyin.
- **Başarı kriteri:** App Store Connect > TestFlight'ta `1.0.0 (1)` derlemesinin **Ready to Test** durumuna geçmesi (ITMS uyarısı/reddi olmadan).
- **Manuel işlem:** Evet (Apple Distribution imzası).

## Adım 5 — TestFlight Internal + Fiziksel iPhone Doğrulaması
- **Nerede:** Fiziksel iPhone (TestFlight)
- **Ne yapılacak:** `docs/release-audit/TEST_REPORT.md` Bölüm 2'deki 7 fiziksel cihaz senaryosunun tamamını (kamera, 60 sn sesli video, hayalet kılavuz, Sandbox IAP + geri yükleme, Sign in with Apple + hesap silme, uçak modu/ağ geçişi, VoiceOver & Instruments) çalıştırın.
- **Başarı kriteri:** 0 çökme, 0 veri kaybı, Sandbox satın alma ve canlı OTP + web onayı uçtan uca başarılı.
- **Manuel işlem:** Evet.

## Adım 6 — App Store İncelemesine Gönderim
- **Nerede:** App Store Connect
- **Ne yapılacak:** Doğrulanmış TestFlight derlemesini 1.0.0 sürümüne bağlayın, **Manuel Yayın (Manually release this version)** seçerek **Submit for Review** yapın.
- **Başarı kriteri:** Apple inceleme onayı sonrası kontrollü yayın.
