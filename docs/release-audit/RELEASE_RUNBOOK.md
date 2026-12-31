# Yayın adımları

Son güncelleme: 31 Aralık 2026. App Store Connect kimliği `6854826560`.

## App Store

- [x] App ID ve Sign in with Apple yetkisi (Xcode otomatik imza)
- [x] Uygulama kaydı, 1.0.0 (1) yüklendi ve sürüme bağlandı
- [x] TR ve EN ad, alt başlık, açıklama, anahtar kelime, adresler, inceleme notu
- [x] TR ve EN iPhone 6,3" ve iPad 13" görselleri
- [x] Kategori, içerik hakları, yaş derecesi (4+), ücretsiz fiyat, ülke: Türkiye
- [x] App Privacy yanıtları girildi
- [ ] App Privacy yanıtlarını yayımlamak (doğruluk beyanı içerir)
- [ ] İnceleme iletişim bilgisi (telefon zorunlu)
- [ ] `report_pack`: fiyat, ülke ve fiyatın göründüğü inceleme görseli (ürün ve TR/EN adları hazır)
- [ ] Paid Applications sözleşmesinin etkin olduğunu görmek
- [ ] Sign in with Apple `.p8` anahtarı: `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` değerleri `apps/web/deploy/.env` içine, sonra `apps/web/scripts/deploy-server.sh`
- [ ] Fiziksel iPhone'da TestFlight turu: kamera, 60 sn video, satın alma ve geri yükleme, Apple ile giriş, hesap silme
- [ ] İncelemeye göndermek

Yeni derleme (Mac):

```zsh
cd /Volumes/ProjectClaude/KiraKanit/apps/ios && xcodegen generate
xcodebuild archive -project KiraKanit.xcodeproj -scheme KiraKanit -destination 'generic/platform=iOS' -archivePath <klasör>/KiraKanit.xcarchive -allowProvisioningUpdates
```

Yüklemeden önce arşivde yetkiyi doğrula: `codesign -d --entitlements - <arşiv>/Products/Applications/KiraKanit.app` çıktısında `com.apple.developer.applesignin` görünmeli.

## Google Play

- [x] İmzalı AAB: `cd apps/android && ./gradlew :app:bundleRelease`
- [x] TR ve EN metinler, simge, tanıtım görseli, telefon ve tablet görselleri (`docs/store/`)
- [ ] Uygulama kaydı (geliştirici politikaları ve ABD ihracat beyanı onayı ister)
- [ ] Mağaza girişi, veri güvenliği ve diğer formlar (`docs/store/privacy-labels.md`)
- [ ] `report_pack` ürünü ve fiyatı
- [ ] Kapalı test: 12 kişi, 14 gün; sonra üretim erişimi başvurusu

## Sunucu

- [ ] Uptime Kuma kaydı (Mac'te, Kuma parolası ister): `ssh -t kutluhan@macmini-server '~/uptime-kuma/monitor-ekle.sh'`
