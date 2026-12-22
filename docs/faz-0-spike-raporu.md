# Faz 0 · Spike GO / NO-GO Raporu

**Karar:** GO

## Kabul ölçütleri

- [x] **Aynı dosyanın iki platformda aynı SHA-256 ve `manifest_sha256` verdiği test:**
  - Tek kaynak: `shared/fixtures/integrity/vectors.json` (4 medya hash, 1 sıralı manifest, 3 saat sapması, 4 IP öneki, 3 Türkçe büyük/küçük harf, 3 PDF dosya adı vektörü).
  - Node referans: `node tools/validate-integrity.mjs` — tüm vektörler geçti.
  - iOS (Swift 6, CryptoKit): `swift test --package-path apps/ios/Packages/KiraKanitCore` — 3/3 test geçti.
  - Android (Kotlin 2.4, JVM `MessageDigest`): `cd apps/android && ./gradlew :core:integrity:test` — tüm testler geçti.
- [x] **PDF'te Türkçe karakter ve 150 fotoğraflı belge boyutu (< 40 MB):**
  - 150 adet yüksek entropili 800×600 JPEG (`q=0.70`), 27 sayfa (1 kapak + 25 foto sayfası + 1 parmak izi/onay eki).
  - Ölçülen boyut: **3.89 MB** (`4,078,484` bayt, 40 MB sınırının çok altında).
  - `PDFKit.PDFDocument` metin doğrulaması: `Kadıköy`, `Şişli`, `Caferağa`, `ğüşıİöçâ` ve tam `manifest_sha256` eksiksiz okundu.
- [x] **Hukuki taslak:** Avukat incelemesine hazır ilk taslak `docs/legal/tutanak-dili-taslak.md` dosyasında oluşturuldu.
- [x] **Veri tabanı ve RLS temeli:** `supabase/migrations/0001_initial_schema.sql` tüm 10 tabloda RLS etkin, kilitli tutanak değiştirilemezlik tetikleyicisi ve özel `report-media` bucket ile hazırlandı.

## Notlar
- Orijinal fotoğraf dosyaları yeniden sıkıştırılmadan SHA-256 ile damgalanır ve özel bucket'a yüklenir; PDF oluşturma aşamasında yalnızca PDF gömülü önizleme katmanı 800×600 JPEG (`q=0.70`) ile boyut bütçesinde tutulur.
- Web onay görünümü ev sunucusu `macmini-server` üzerinde Docker + Cloudflare Tunnel (`kirakanit.kutluhangil.dev`) ile yayınlanacak şekilde plana işlendi.
