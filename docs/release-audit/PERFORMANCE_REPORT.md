# KiraKanıt — Performance Report

- **Ölçüm Tarihi:** 31 Aralık 2026
- **Ölçüm Ortamı:** macOS 26.3 (Apple Silicon), Xcode 27.3, iOS 27.3 Simülatör (`iPhone Duo`), `swift test` (macOS arm64), Release build (`generic/platform=iOS`).
- **Önemli Not:** Fiziksel iPhone cihazına erişim olmadığı için Apple Instruments (`Time Profiler`, `Allocations`, `Leaks`, `Energy Log`, 120 Hz ProMotion gerçek kare süresi) ölçümleri **NOT VERIFIED** olarak işaretlenmiştir; uydurma rakam verilmemiştir.

---

## 1. Tespit Edilen Darboğazlar ve Uygulanan İyileştirmeler

| Darboğaz | Etkilenen Dosya | Uygulanan Düzeltme |
|---|---|---|
| **Ana thread'de 60–120fps tam çözünürlüklü JPEG çözme** (`UIImage(data:)` sürükleme jestlerinde her karede tekrar çalışıyordu) | `RoomDetailView.swift`, `SecondaryViews.swift` (`ComparisonPaneView`), `DamageAndMetersViews.swift` (`DamageAnnotationView`), `GuidedCaptureView.swift` (`ghostImage` render başına 3 kez diskten çözülüyordu) | `MediaThumbnailCache` (`NSCache`, 48 MB maliyet sınırı) ve `AsyncMediaImageView` eklendi; tüm görseller `Task.detached` içinde `CGImageSourceCreateThumbnailAtIndex` ile hedef boyuta küçültülerek önbelleklenir. |
| **Ana thread'de PDF oluşturma & `PDFDocument` sıfırlanması** | `PdfExportSheet.swift` | `ReportPdfBuilder.buildPdfAsync` arka plan iş parçacığına taşındı; `PdfKitRepresentable.updateUIView` gereksiz yeniden belge oluşturmayı önleyecek şekilde `Coordinator` ile korundu. |
| **EXIF yönü düzeltilirken PDF şişmesi & 100 MB riski** | `PdfSpikeGenerator.swift` | İlk düzeltmede ham bitmap gömülünce 150 fotoğraflı PDF 20.38 MB / 3.04 sn'ye çıktı; hızlı yol (dik JPEG doğrudan gömme) + yön dönüşümlü karelerin 0.72 JPEG yeniden kodlaması ile tekrar **3.89 MB / 1.65 sn** seviyesine indirildi. |
| **Video yüklemede çift RAM tamponlama (50 MB)** | `CloudClient.swift`, `CameraCaptureBridge.swift`, `apps/web/src/app/api/v1/media/upload/route.ts`, `media/[id]/route.ts` | iOS `URLSession.upload(for:fromFile:)` + `.mappedIfSafe`, sunucu tarafında `req.body.getReader()` disk akışı ve `fs.createReadStream` + HTTP `Range`/`206` yanıtı eklendi. |
| **SQLite tam tablo taramaları ve N+1 indeks eksikliği** | `apps/web/src/lib/db.ts`, `dogrula/[manifest]/page.tsx` | `lower(manifest_sha256)` indeks engelleyici kaldırıldı; `damages(media_id)`, `auth_otps(email, created_at DESC)`, `sessions(user_id/expires_at)`, `properties(owner_id)` dahil 8 eksik indeks eklendi. |

---

## 2. Ölçülen Değerler (Önce / Sonra)

| Metrik | Önce | Sonra | Ölçüm Yöntemi |
|---|---|---|---|
| **150 fotoğraflı Türkçe PDF boyutu** | 3.89 MB (EXIF bozuk / düz çizim) -> ara sürüm 20.38 MB | **3.89 MB** (`4,083,335` bayt, EXIF + aspect-fit + sarılı metin dahil) | `swift test --package-path apps/ios/Packages/KiraKanitCore` (`test150PhotosTurkishPdfUnder40MB`) |
| **150 fotoğraflı Türkçe PDF üretim süresi** | 1.578 sn -> ara sürüm 3.036 sn | **1.647 sn** | `KiraKanitCoreTests` |
| **54 fotoğraf (9 oda × 6 adım) SHA-256 + disk yazımı + manifest** | < 10 sn bütçesi | **< 0.10 sn** (tüm `KiraKanitAppTests` 10 test toplam ~2.2 sn) | `xcodebuild test` (`iPhone Duo` simülatör) |
| **iOS Release `.app` paket boyutu** | 7.5 MB (`KiraKanit` ikili 5.7 MB, dSYM 9.9 MB) | **8.9 MB** (dSYM **13 MB**, `PrivacyInfo.xcprivacy` + `MediaThumbnailCache` + `StoreKit 2` + `CryptoKit` dahil) | `du -sh Release-iphoneos/KiraKanit.app` |
| **Web sunucu konteyner bellek limiti** | 512 MB (50 MB yüklemede OOM riski) | 512 MB (akış tabanlı upload/download + 10k rate-limit üst sınırı) | `deploy/compose.yaml` + kod doğrulaması |

---

## 3. Ölçülemeyen Noktalar (NOT VERIFIED — Fiziksel Cihaz Gerekli)

- Gerçek iPhone Cold Start / Warm Start süreleri (Apple Instruments App Launch)
- 120 Hz ProMotion ekranda `ComparisonPaneView` sürgü kaydırma ve `RoomDetailView` scroll kare süreleri (Core Animation / SwiftUI Instruments)
- 150 gerçek 12–48 MP HEIC/JPEG fotoğraflı tutanakta uzun oturum bellek zirvesi (`Allocations` / `Leaks` / Jetsam)
- 60 saniyelik video kaydı + arka plan yükleme sırasında pil ve termal profil (`Energy Log`)
