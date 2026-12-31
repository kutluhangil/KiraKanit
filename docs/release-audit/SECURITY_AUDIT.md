# KiraKanıt — Security Audit Report

- **Denetim Tarihi:** 31 Aralık 2026
- **Referans Çerçeve:** OWASP MASVS / MASTG, Apple Platform Security, KVKK md. 12

## 1. Tehdit Modeli ve Veri Akışı

- **Varlıklar:** Ev içi yüksek çözünürlüklü fotoğraf/videolar, taşınmaz açık adresleri, kira/depozito tutarları, tarafların ad/e-posta bilgileri, oturum jetonları, tek kullanımlık web onay bağlantıları ve HMK md. 199 bütünlük özetleri (`manifest_sha256`).
- **Akış:**
  1. İstemci (iOS/Android) varsayılan olarak **yerel öncelikli** çalışır; orijinal fotoğraf/videolar cihazda SHA-256 ile özetlenir ve `.completeFileProtectionUnlessOpen` ile saklanır.
  2. Kullanıcı bulut hesabı açtığında (E-posta OTP veya Sign in with Apple), oturum jetonu iOS Keychain'de `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` ile saklanır ve temiz kurulumda eski Keychain kalıntısı temizlenir.
  3. Paylaşım başlatıldığında medya dosyaları TLS 1.3 (Cloudflare Tunnel) üzerinden `https://kirakanit.kutluhangil.dev/api/v1/media/upload` uç noktasına diskten akışla (stream) gönderilir; sunucu SHA-256 ve magic-byte doğrulaması yapar.
  4. Karşı taraf `/onay/[token]` üzerinden 15 dakikalık HMAC-SHA256 imzalı özel medya URL'lerini görür ve 6 haneli tek kullanımlık e-posta koduyla onaylar; tutanak veritabanı tetikleyicileriyle kilitlenir.

## 2. Kontrol Edilen Alanlar

| Alan | Durum | Özet Kanıt |
|---|---|---|
| Secrets & Git Geçmişi | **PASS** | `git log --all` taramasında `.env`, `.p8`, `.p12`, `.jks`, `tunnel.env` sızıntısı yok; `apps/web/deploy/.env` ve `tunnel.env` `.gitignore`'da doğrulandı. `APP_SECRET` üretimde `<32` karakterse fail-closed hata verir. |
| Authentication | **PARTIAL** | 256-bit rastgele oturum jetonu SHA-256 özetli saklanır; `/api/v1/auth/logout` eklendi; OTP HMAC-SHA256 + `timingSafeEqual` + 5 deneme kilidi; Apple `RS256` + `email_verified` + `nonce` + JWKS 1 saat önbellek. **Kalan:** Apple `/auth/revoke` için `.p8` sunucu anahtarı henüz tanımlanmadı. |
| Authorization (IDOR/BOLA) | **PASS** | `reports/sync`, `reports/share`, `reports/[id]/status`, `media/upload`, `media/[id]` tamamında `owner_id`, `property_id`, kilit durumu ve alt-kayıt sahipliği doğrulanır. |
| Locked Evidence Integrity | **PASS** | SQLite `BEFORE UPDATE ON reports` + 5 alt tablo için `BEFORE INSERT/UPDATE` tetikleyicileri (`db.ts`) + `media/upload` disk üzerine yazma engeli (`409`). `test-server-logic.mjs` ile doğrulandı. |
| Input Validation & Upload | **PASS** | Katı ID regex (`/^[a-zA-Z0-9_-]{1,64}$/`), dosya adı uzantı beyaz listesi, magic-byte doğrulaması (JPEG/PNG/WebP/MP4-MOV), 50 MB akış sınırı (OOM korumalı), 2 MB JSON sync sınırı, kullanıcı kökü (`ownerRoot`) path containment. |
| Network & Security Headers | **PASS** | HTTPS zorunlu, ATS istisnası yok, `next.config.ts` güvenlik başlıkları canlı doğrulandı (`CSP`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, `X-Content-Type-Options: nosniff`, `Permissions-Policy`, `HSTS`, `/onay/*` için `no-store` + `noindex`, `X-Powered-By` kapalı). |
| Rate Limiting & DoS | **PASS** | Tüm API rotalarında (`auth/otp`, `auth/verify`, `auth/apple`, `auth/logout`, `auth/delete`, `reports/sync`, `reports/share`, `reports/[id]/status`, `media/upload`, `media/[id]`, `api/otp`, `api/approve`) aktif; `rateLimit.ts` 10.000 bucket üst sınırı ve 30 sn sweep throttle ile bellek sızıntısına karşı korumalı; üretimde yalnız `CF-Connecting-IP` esas alınır. |
| Logging & PII Leakage | **PASS** | iOS üretim kodunda `print`/`debugPrint`/`NSLog` ile PII/token sızıntısı yok; backend tüm API hatalarında ham SQLite/sistem mesajlarını gizleyip jenerik Türkçe mesaj döner. |
| Dependencies (Supply Chain) | **PASS** | `next` `16.1.1` -> `16.5.3` yükseltildi; `npm audit --omit=dev` -> **0 vulnerabilities**. iOS hedefinde 3. taraf harici SDK yok (yalnız Apple sistem framework'leri + yerel `KiraKanitCore`). |
| Local Storage Protection | **PASS** | iOS: Keychain (`AfterFirstUnlockThisDeviceOnly`) + `.completeFileProtectionUnlessOpen` + temiz kurulumda Keychain sıfırlama + çıkışta kuyruk/yerel izolasyon + temp PDF silme. Android: `AndroidKeyStore` AES-256-GCM şifreli oturum jetonu (`KeystoreTokenCipher`) + otomatik eski token göçü + çıkışta `signOutRemote` + `WorkManager.cancelAll` + yerel temizlik. |
| WebView / Deep Links | **NOT APPLICABLE** | iOS uygulamasında `WKWebView` veya özel URL scheme / Universal Link handler bulunmamaktadır. |

## 3. Canlı ve Gerçek HTTP E2E Doğrulama Kanıtları (31 Aralık 2026)

- **Gerçek Next.js 16.5.3 standalone HTTP E2E (`apps/web/scripts/test-api-e2e.mjs` — 12/12 PASS):**
  - SVG->JPEG magic-byte reddi (`415`), `..` path traversal reddi (`400`), istemciden sahte `"approved"` statüsünün `'draft'` olarak zorlanması, kiracılar arası IDOR tutanak üzerine yazma reddi (`403`), yabancı çocuk ID çakışma reddi (`409`), yetkisiz medya erişim reddi (`403`), HTTP `Range`/`206` + `nosniff` + `no-store`, yanlış alıcı e-posta reddi (`403`), tek kullanımlık onay kilitleme (`200`) + tekrar kullanım reddi (`409`), kilitli tutanak medya üzerine yazma reddi (`409`), `/api/v1/auth/logout` sonrası anında `401`, `/api/v1/auth/delete` sonrası `users` + `auth_otps` + `reports` + disk medya klasörü silinmesi.
- **Canlı sunucu (`https://kirakanit.kutluhangil.dev`):**
  - `curl -sSI https://kirakanit.kutluhangil.dev/onay/demo` -> `HTTP/2 200`, `x-frame-options: DENY`, `referrer-policy: no-referrer`, `x-content-type-options: nosniff`, `cache-control: no-store, max-age=0`, `x-robots-tag: noindex, nofollow`, `content-security-policy` aktif, `x-powered-by` yok.
  - `POST /api/v1/auth/logout` / `sync` / `upload` (yetkisiz) -> `401`; `GET /api/v1/media/..%2F..%2Fetc%2Fpasswd` -> `400`.
  - `npm audit --omit=dev` -> `found 0 vulnerabilities`.

## 4. Kalan Güvenlik Aksiyonları

1. **P1 (Manuel - Apple Developer):** Sign in with Apple Server-to-Server `.p8` anahtarı oluşturulup `apps/web/deploy/.env` içine `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` eklenmeli (hesap silmede Apple `/auth/revoke` çağrısı için).
2. **P3 (Operasyon):** Sunucu konteyneri `node:24-alpine` ve `cloudflared` sürümlerinin aylık manuel `apt`/imaj güncellemeleriyle takip edilmesi.
