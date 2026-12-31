# KiraKanıt — Privacy Data Inventory & Store Labels

- **Denetim Tarihi:** 31 Aralık 2026
- **Privacy Policy URL:** `https://kirakanit.kutluhangil.dev/gizlilik` (HTTPS, herkese açık, mobil uyumlu, uygulama içinden erişilebilir)
- **Destek / KVKK İletişim:** `destek@kutluhangil.dev`
- **ATT (App Tracking Transparency):** **Gerekmez.** IDFA, reklam SDK'sı veya çapraz uygulama takibi yoktur (`NSPrivacyTracking = false`).

---

## 1. Veri Envanteri (Koddan Doğrulanmış)

| Veri Türü | Toplama Yöntemi | Amaç | Saklandığı Yer | 3. Taraf Paylaşım | Saklama Süresi | Silme Yöntemi | Kimlikle Bağlı | Takip |
|---|---|---|---|---|---|---|---|---|
| **E-posta adresi** | Kullanıcı girişi (OTP) veya Sign in with Apple / karşı taraf onayı | Hesap doğrulama, tek kullanımlık 6 haneli kod, onay kaydı | Cihaz (Keychain/JSON) + Ev sunucusu SQLite (`users`, `auth_otps`, `approvals`, `report_invites`) | Yalnız OTP iletimi için **Resend API** (`api.resend.com`) | Hesap aktifken (`auth_otps` 24 saat sonra otomatik temizlenir) | Uygulama içi hesap silme (`POST /api/v1/auth/delete`) tümünü siler | Evet | Hayır |
| **Kullanıcı kimliği (`userId`, `apple_sub`)** | Sunucu UUID / Apple kimlik doğrulaması | Oturum ve mülk sahipliği izolasyonu | Cihaz Keychain + Sunucu SQLite (`users`, `sessions`) | Yok (Apple `/auth/revoke` yalnız silmede) | Hesap aktifken (`sessions` 90 gün veya çıkışta hemen silinir) | Hesap silme / çıkış | Evet | Hayır |
| **Taşınmaz fiziksel adresi ve kat/daire** | Mülk oluşturma formu | Tutanak kapağı, PDF ve karşı taraf onayı | Cihaz JSON + (paylaşım açılırsa) Sunucu SQLite (`properties`) | Yalnız kullanıcının davet ettiği karşı taraf (`/onay/[token]`) | Hesap aktifken | Tutanak silme / Hesap silme | Evet | Hayır |
| **Oda fotoğrafları ve ≤60 sn videolar** | Kamera / Fotoğraf Arşivi | Giriş-çıkış durum kaydı, hasar işaretleme, PDF, karşı taraf onayı | Cihaz `Documents/media/` (`.completeFileProtectionUnlessOpen`) + (paylaşım açılırsa) Ev sunucusu `/srv/data/apps/kirakanit/media/<userId>/` | Yalnız 15 dk HMAC imzalı URL ile davetli karşı taraf | Hesap aktifken | Medya/tutanak silme / Hesap silme (diskten `rmSync`) | Evet | Hayır |
| **Taraf adları, hasar notları, depozito, sayaçlar** | Form / OCR (cihaz içi Vision/ML Kit) | Tutanak içeriği | Cihaz JSON + (paylaşım açılırsa) Sunucu SQLite | Yalnız davetli karşı taraf | Hesap aktifken | Tutanak silme / Hesap silme | Evet | Hayır |
| **Yaklaşık konum (yalnız il/ilçe — iOS)** | Kullanıcı "Konumdan doldur" düğmesine basarsa `CoreLocation` + `MapKit` | Mülk formundaki İl alanını doldurmak | Yalnız metin olarak mülk `city` alanında (GPS koordinatı saklanmaz) | Yok | Mülk kaydıyla aynı | Tutanak / hesap silme | Evet (kaydedilirse) | Hayır |
| **Kısmi IP öneki (ilk 2 oktet)** | Yalnız web `/api/approve` isteğinde `CF-Connecting-IP` | Onay kaydı bütünlük kanıtı (tam IP kaydedilmez) | Sunucu SQLite (`approvals.ip_prefix`) | Yok | Hesap/tutanak aktifken | Hesap silme | Hayır | Hayır |

---

## 2. App Store Connect Privacy Labels (Önerilen Birebir İşaretlemeler)

- **Data Used to Track You:** Hiçbiri (None)
- **Data Linked to You (App Functionality):**
  - **Contact Info:** Email Address, Physical Address, Name (taraf adları)
  - **User Content:** Photos or Videos, Other User Content (hasar/sayaç/depozito notları)
  - **Identifiers:** User ID
  - **Location:** Coarse Location (yalnız iOS — kullanıcı isteğe bağlı düğmeye basarsa)
- **Data Not Collected:** Health & Fitness, Financial Info (ödemeler Apple StoreKit üzerinden yürür; kart bilgisi toplanmaz), Sensitive Info, Browsing/Search History, Contacts, Diagnostics/Crash Analytics, Advertising Data.

## 3. `PrivacyInfo.xcprivacy` Uyum Doğrulaması
- `NSPrivacyTracking`: `false`
- `NSPrivacyAccessedAPITypes`:
  - `NSPrivacyAccessedAPICategoryUserDefaults` -> `CA92.1` (`@SceneStorage` ve `UserDefaults.standard` temiz kurulum işareti için)
  - `NSPrivacyAccessedAPICategoryFileTimestamp` -> `C617.1` (uygulama kapsayıcısındaki yerel medya/tutanak dosya yönetimi için)
- **Hukuki Not:** KVKK md. 10 aydınlatma metni ve md. 11 başvuru hakları `https://kirakanit.kutluhangil.dev/gizlilik` sayfasında yer almaktadır; nihai ticari/şirketleşme aşamasında resmî veri sorumlusu unvanı/MERSİS bilgisi ayrıca eklenmelidir.
