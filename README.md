# KiraKanıt

Çift onaylı kira teslim tutanağı. Eve girişte ve çıkışta oda oda fotoğraf/video kaydı, SHA-256 parmak izi, sunucu zaman damgası, iki tarafın kendi telefonundan veya web'den onayı, Türkçe etiketli PDF tutanak ve çıkışta giriş fotoğraflarıyla yan yana karşılaştırma.

> KiraKanıt hukuki geçerlilik vaat etmez; delil olarak sunulabilecek tarihli ve değiştirilemez kayıt tutar.

- **Plan:** [kirakanit-plan.md](./kirakanit-plan.md)
- **Tasarım:** [docs/design-handoff/](./docs/design-handoff/)
- **Hukuk taslağı:** [docs/legal/tutanak-dili-taslak.md](./docs/legal/tutanak-dili-taslak.md)
- **iOS:** Swift 6, SwiftUI, Liquid Glass, iPhone Duo uyumlu (`apps/ios/`)
- **Android:** Kotlin, Jetpack Compose, Material 3 Expressive, Android Fold uyumlu (`apps/android/`)
- **Web onay görünümü:** Next.js, Docker + Cloudflare Tunnel (`apps/web/`, `kirakanit.kutluhangil.dev`)
- **Arka uç:** Supabase Postgres + RLS + Storage + Edge Functions (`supabase/`)
- **Paylaşılan çekirdek:** `shared/tokens/tokens.json`, `shared/strings/`, `shared/fixtures/integrity/`

## Hızlı komutlar

```bash
# Tasarım token'ları ve yerelleştirme dosyalarını üret
node tools/gen-tokens.mjs
node tools/gen-strings.mjs

# Çapraz platform bütünlük test vektörlerini doğrula
node tools/validate-integrity.mjs

# iOS çekirdek ve uygulama testleri
swift test --package-path apps/ios/Packages/KiraKanitCore
xcodebuild -project apps/ios/KiraKanit.xcodeproj -scheme KiraKanit -destination 'platform=iOS Simulator,name=iPhone Duo' test

# Android çekirdek ve uygulama testleri
cd apps/android && ./gradlew testDebugUnitTest
```
