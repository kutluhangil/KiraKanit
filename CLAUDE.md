# CLAUDE.md

## Proje
KiraKanıt: Çift onaylı kira teslim tutanağı (iOS SwiftUI + Android Jetpack Compose + Next.js web; ortak "Maket" tasarım dili). Plan: `./kirakanit-plan.md` (tek doğruluk kaynağı).

## Git kuralları (kalıcı, tüm projeler)
- Her fazın sonunda ve iş bitince kontroller (lint, tip, test, derleme) geçtiyse `git commit` ve `git push`'u sormadan yap; yaptığını tek satırla bildir.
- Commit öncesi sır taraması yap; zorla push (`--force`) yok.
- Branch AÇMA (`git branch` / `git checkout -b` yok). Mevcut `main` branch'inde çalış.
- Commit mesajına ya da herhangi bir dosyaya "Co-Authored-By: Claude" ya da başka bir AI imzası EKLEME. Yalnız Kutluhan'ın git kimliği kullanılır.

## Çalışma biçimi
- Fazları `kirakanit-plan.md`'deki sırayla uygula. Bir faz bitmeden sonrakine geçme.
- Her faz sonunda: derle, testleri koş, kabul ölçütlerini tek tek işaretle, kısa özet yaz.
- Önce iOS ekranı, aynı faz içinde Android karşılığı.
- `shared/tokens/tokens.json` ve `shared/strings/*.json` dışında renk, boşluk ya da metin sabiti yazma.
- Üretilen dosyaları (`Tokens.swift`, `Tokens.kt`, `Localizable.xcstrings`, `strings.xml`) elle düzenleme; `tools/` üreticilerini çalıştır.
- Ortak bütünlük kuralları ve test vektörleri `shared/fixtures/integrity/vectors.json` iki platformda birebir koşar.
- Web onay görünümü (`apps/web/`) ev sunucusu `macmini-server` üzerinde Docker + Cloudflare Tunnel (`kirakanit.kutluhangil.dev`) olarak yayınlanır.
- Belirsizlikte `kirakanit-plan.md`'deki "Açık sorular" bölümüne ekle ve en güvenli varsayımla devam et.

## Komutlar
- Token üretimi: `node tools/gen-tokens.mjs`
- String üretimi: `node tools/gen-strings.mjs`
- String denetimi (TR/EN eşliği, kullanılmayan anahtar): `python3 tools/check-strings.py`
- Bütünlük vektör doğrulama: `node tools/validate-integrity.mjs`
- iOS paket testi: `swift test --package-path apps/ios/Packages/KiraKanitCore`
- iOS uygulama testi: `xcodebuild -project apps/ios/KiraKanit.xcodeproj -scheme KiraKanit -destination 'platform=iOS Simulator,name=iPhone Duo' test`
- Android birim testi: `cd apps/android && ./gradlew testDebugUnitTest :app:lintDebug`
- Web build/test: `cd apps/web && node scripts/test-server-logic.mjs && npm run build`
- Android sürüm paketi: `cd apps/android && ./gradlew :app:bundleRelease` (imza için git dışı `key.properties` gerekir)
