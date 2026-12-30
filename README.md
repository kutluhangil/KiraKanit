<div align="center">

<img src="docs/media/hero.svg" alt="KiraKanıt — room-by-room rental handover record with SHA-256 photo fingerprints, side-by-side move-in and move-out comparison, and dual-party locked approval" width="100%">

<p>
  <img alt="iOS" src="https://img.shields.io/badge/iOS%2026%2B-SwiftUI%20Liquid%20Glass-1d3b6e?style=for-the-badge&labelColor=0b121d">
  <img alt="Android" src="https://img.shields.io/badge/Android-Compose%20M3%20Expressive-c46a00?style=for-the-badge&labelColor=0b121d">
  <img alt="Web" src="https://img.shields.io/badge/Self--Hosted%20API%20%26%20Web-Next.js%2016%20%C2%B7%20SQLite-1d3b6e?style=for-the-badge&labelColor=0b121d">
  <img alt="Integrity" src="https://img.shields.io/badge/Integrity-SHA--256%20Manifest-9db8ec?style=for-the-badge&labelColor=0b121d">
</p>

<p><em>Document a rental property room by room at move-in, let both sides approve without requiring an app install,<br>
and compare move-out side by side against SHA-256 fingerprinted records in a Turkish PDF report.</em></p>

</div>

<img src="docs/media/divider.svg" width="100%" alt="">

## The problem it solves

In Türkiye, security deposit disputes usually come down to what the apartment looked like on day one. Under Turkish Code of Obligations (TBK) articles 316 and 334, normal wear and tear cannot be deducted from a deposit, while proving abnormal damage requires evidence — yet handover records are still handled on ad-hoc Word templates and scattered chat photos without timestamps or matching angles.

**KiraKanıt** turns move-in and move-out handovers into a structured, dual-approved record. Every room follows a 6-step guided shoot (`wide`, `walls`, `floor`, `ceiling`, `doors_windows`, `appliances`), every raw photo or ≤ 60 s video is fingerprinted on-device with SHA-256 before upload, and the counterparty reviews and approves or disputes via a web link using a single-use email code. Once approved, the report locks; any change opens version `v+1` while preserving the original locked version.

> **Honest legal boundary.** KiraKanıt does not produce a notarized deed or a Law No. 5070 qualified electronic signature, and does not promise court validity. It creates a timestamped, tamper-evident record with SHA-256 media fingerprints that either party can present as supporting evidence.

<img src="docs/media/divider.svg" width="100%" alt="">

## Running on iOS 27 & iPhone Duo

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/store/screenshots/iphone-18-pro-main.png" alt="KiraKanıt on iPhone 18 Pro with Liquid Glass tab bar and room progress card" width="320"></td>
    <td width="50%" align="center"><img src="docs/store/screenshots/iphone-duo-cover.png" alt="KiraKanıt on iPhone Duo cover display with Source Serif 4 typography and room pills" width="320"></td>
  </tr>
  <tr>
    <td align="center"><code>iPhone 18 Pro</code> · Liquid Glass tab bar, room progress pills, pending amber status</td>
    <td align="center"><code>iPhone Duo</code> · cover display; inner 7.6" screen switches to 3-column <code>NavigationSplitView</code></td>
  </tr>
</table>

<img src="docs/media/divider.svg" width="100%" alt="">

## Features

| | |
|---|---|
| **Guided 6-step room capture + Ghost overlay** | Smart room templates by apartment type (`1+0`, `1+1`, `2+1`, `3+1`, `Dubleks`) and furnished/unfurnished checklists; live camera viewfinder (`AVCaptureSession` / `CameraX`) with framing guide, ≤ 60 s video cap, gallery picker, and a 30% transparent move-in ghost overlay during move-out capture. |
| **Normalized damage markup & room gallery** | Drag a circle directly on a photo with five severity levels (`Çizik`, `Kırık`, `Leke`, `Eksik`, `Çalışmıyor`) stored as `[0, 1]` coordinates; circles render directly over photos in the room gallery, comparison view, web approval view (SVG), and exported PDFs. |
| **Turkey handover & TBK 334/335 fields** | Paint condition, itemized key/tag/remote/site-card inventory, deposit record (TL/USD/EUR/Gram Gold), dues-clearance declaration, combi/dampness/window/plumbing quick checks, meter subscriber numbers, and move-out TBK md. 335 key-handover statement. |
| **Meter readings + OCR** | Electric (`kWh`), water (`m³`), and gas (`m³`) readings plus utility subscriber numbers (`İSKİ`, `İGDAŞ`, `CK` etc.) with on-device Vision OCR (iOS) and ML Kit OCR (Android). |
| **On-device SHA-256 & manifest** | Original files are hashed before upload without recompression; all media entries sort deterministically into a single `manifest_sha256` bound to the approval record. |
| **Clock drift detection** | Compares `captured_at_device` with `received_at_server` and flags gaps over 5 minutes (`300 s`) directly in the PDF integrity appendix. |
| **No-app counterparty web approval** | `apps/web` (`/onay/[token]`) serves 15-minute HMAC-signed private media URLs directly from the self-hosted server, verifies email with a 6-digit single-use OTP, records only the first two IP octets, and locks the report. |
| **Immutable locking & versioning** | SQLite trigger (`trg_prevent_locked_report_mutation`) and local stores block edits once approved; modifications spawn `v+1` while retaining prior locked versions. |
| **Move-out comparison** | Clones the move-in room template, carries existing damages forward with a `Girişte vardı` badge, and pairs photos by `step_key` using a haptic drag slider on phones or crease-cleared side-by-side panes on foldables. |
| **Turkish PDF export + QR verification** | Generates `KiraKanit_<il>_<tarih>_<giris\|cikis>_v<n>.pdf` with embedded `Source Serif 4` / `Inter` fonts, cover verification QR (`/dogrula/<manifest_sha256>`), Turkey handover summary, photos with drawn damage circles, SHA-256 appendix, optional wet-signature lines (HMK md. 205/1), and legal disclaimer (150-photo benchmark: **3.89 MB**). |
| **Resumable background uploads** | Persistent upload queues on iOS (`ServerMediaTransport`) and Android (`WorkManager` `CoroutineWorker` with Wi-Fi-only option) resume cleanly after disconnects with server-side SHA-256 verification. |
| **Foldable & tabletop postures** | iOS `NavigationSplitView` on `.regular` width (`iPhone Duo` inner display); Android `WindowInfoTracker` `FoldingFeature` tabletop capture posture and 28 dp center crease clearance. |
| **Local-first & KVKK-compliant (Türkiye-hosted)** | Data stays on-device until the user shares or backs up; self-hosted Türkiye backend (`macmini-server`, SQLite WAL + private media directory) avoids cross-border storage transfers (KVKK md. 9); in-app account/data deletion and `/gizlilik` policy included. Zero tracking, zero ads. |

<img src="docs/media/divider.svg" width="100%" alt="">

## Integrity rules, shared across platforms

One fixture file ([shared/fixtures/integrity/vectors.json](shared/fixtures/integrity/vectors.json)) drives identical tests in Node, Swift (`CryptoKit`), and Kotlin (`MessageDigest`). If any platform diverges by a byte or locale rule, CI fails.

| Rule | Verified by |
|---|---|
| Raw bytes hashed unmodified with lowercase hex SHA-256 | 4 cross-platform byte/UTF-8/JPEG vectors |
| Canonical manifest sorted by `(roomSort, roomId, stepKey, mediaId)` | Deterministic `v1` manifest vector across Node, Swift, Kotlin |
| Device vs server clock drift > `300 s` triggers PDF note | 3 boundary vectors (`30 s`, `300 s`, `301 s`) |
| Counterparty IP stored as prefix only (first two octets / groups) | 4 IPv4, IPv6, and invalid-input vectors |
| Turkish locale casing (`i → İ`, `ı → I`, `İ → i`, `I → ı`) | 3 Turkish case vectors (`tr_TR`) |
| ASCII-safe PDF filename `KiraKanit_<il>_<tarih>_<giris\|cikis>_v<n>.pdf` | 3 Turkish city/kind/version vectors |

```mermaid
flowchart LR
  CAM[iOS / Android Camera & Gallery] --> HASH[On-device SHA-256<br/>original bytes]
  HASH --> LOCAL[(Local JSON + Media Dir)]
  LOCAL --> QUEUE[Resumable Upload Queue<br/>URLSession · WorkManager]
  QUEUE --> STORAGE[(Self-Hosted Server · macmini-server<br/>SQLite WAL + Private Media Dir)]
  STORAGE --> SHARE[POST /api/v1/reports/share<br/>hashed token + manifest_sha256]
  SHARE --> WEB[Next.js Web View<br/>kirakanit.kutluhangil.dev/onay/token]
  WEB --> OTP[POST /api/otp<br/>6-digit email code]
  OTP --> APPROVE[POST /api/approve<br/>IP prefix + lock report]
  LOCAL --> PDF[Turkish Tagged PDF<br/>CoreGraphics · PdfDocument]
```

<img src="docs/media/divider.svg" width="100%" alt="">

## Screens, routes & self-hosted API

| Surface | Path / Entry | Role |
|---|---|---|
| **iOS App** | `apps/ios/Features/` | `RootView` (TabView / `NavigationSplitView`), `ReportOverviewView`, `RoomDetailView`, `TurkeyDetailsEditorSheet`, `PropertyFormView`, `GuidedCaptureView`, `DamageAnnotationView`, `DamagesAndMetersView`, `ComparisonPaneView`, `ApprovalAndVersionSheet`, `PdfPreviewSheet`, `PaywallSheet` |
| **Android App** | `apps/android/app/` | `MainActivity` (adaptive rail / bottom bar + `FoldingFeature`), `RoomDetailScreen`, `TurkeyDetailsEditorScreen`, `PropertyFormScreen`, `GuidedCaptureScreen`, `DamageAnnotationScreen`, `DamagesAndMetersScreen`, `ApprovalAndVersionScreen`, `AndroidPdfReportExporter` (`FileProvider`) |
| **Web & Self-Hosted API** | `apps/web/src/app/` | `/`, `/health`, `/gizlilik`, `/dogrula/[manifest]`, `/onay/[token]`, `/api/otp`, `/api/approve`, `/api/v1/{auth,media,reports}/*` (with rate-limiting, 5-try OTP lock, and `/api/v1/reports/[id]/status` sync) backed by Node 24 SQLite WAL + 15-min HMAC-signed private media |

<img src="docs/media/divider.svg" width="100%" alt="">

## Where it stands

| Layer | Status |
|---|---|
| Shared tokens, strings & 18 integrity vectors | Complete — generated cleanly for iOS and Android (`node tools/validate-integrity.mjs`) |
| iOS app (`KiraKanitCore`, `KiraKanitTests`, `KiraKanitUITests`) | Complete — Keychain self-hosted Auth (Email OTP + Sign in with Apple), cloud sync & share link, StoreKit 2 paywall enforcement, Turkey handover editor, live `AVCaptureSession` + move-in ghost overlay, PDF QR + damage circles + wet-signature block, 3 core tests, 9 app tests, and XCUITest passing on `iPhone Duo` |
| Android app (`:core:integrity`, `:app`, `WorkManager`, `FoldingFeature`) | Complete — multi-page photo/font PDF exporter with QR, damage circles & optional wet-signature block, Turkey handover editor, `CameraX` + move-in ghost overlay, ML Kit meter OCR, ≤60 s video capture, Play Billing KTX, self-hosted Auth/sync, unit tests and debug APK passing |
| Self-hosted API & Web (`apps/web`) | Live — deployed on `macmini-server` (Türkiye) via Node 24 + SQLite WAL + Docker + Cloudflare Tunnel at `https://kirakanit.kutluhangil.dev` with live `RESEND_API_KEY` OTP delivery and automated SQLite/HMAC tests (`apps/web/scripts/test-server-logic.mjs`) |
| Legal & KVKK review | Complete — TBK 316/334/335, HMK 198/199/202/205/400, Law No. 5070, TKHK 61 & 2024 KVKK md. 9/10/11 reviewed and applied ([hukuki-arastirma-ve-inceleme.md](docs/legal/hukuki-arastirma-ve-inceleme.md)) |
| Remaining external steps | App Store Connect & Google Play Console TL pricing + submission |

<img src="docs/media/divider.svg" width="100%" alt="">

## Türkçe özet

**KiraKanıt**, kiracı ve ev sahiplerinin eve girişte ve çıkışta taşınmazın durumunu oda oda fotoğraflayıp kayda geçirmesi için geliştirilmiş yerel iOS (SwiftUI Liquid Glass), Android (Jetpack Compose Material 3 Expressive) ve web onay uygulamasıdır. Her oda 6 adımlı rehberli çekimle kaydedilir; orijinal fotoğraf ve en fazla 60 saniyelik videolar sıkıştırılmadan cihazda SHA-256 ile damgalanır, hasar noktaları normalize koordinatla işaretlenir ve elektrik/su/doğalgaz sayaçları OCR destekli onaylanır. Karşı taraf uygulama indirmeden web bağlantısından tek kullanımlık e-posta koduyla tutanağı onaylar veya itiraz notu düşer; onaylanan sürüm kilitlenir ve değişiklik yeni sürüm (`v+1`) açar. Çıkış tutanağı girişteki hasarları "Girişte vardı" rozetiyle taşır, giriş ve çıkış fotoğraflarını yan yana karşılaştırır ve Türkçe PDF tutanak üretir.

<img src="docs/media/divider.svg" width="100%" alt="">

## Development

```sh
# Regenerate Swift & Kotlin design tokens and TR/EN string catalogs
node tools/gen-tokens.mjs
node tools/gen-strings.mjs

# Run cross-platform SHA-256, manifest, clock-drift, IP-prefix & Turkish-locale vectors
node tools/validate-integrity.mjs

# iOS core package (incl. 150-photo Turkish PDF benchmark) & iPhone Duo app/UI tests
swift test --package-path apps/ios/Packages/KiraKanitCore
cd apps/ios && xcodegen generate && cd ../..
xcodebuild -project apps/ios/KiraKanit.xcodeproj -scheme KiraKanit -destination 'platform=iOS Simulator,name=iPhone Duo' test

# Android unit tests & debug APK
cd apps/android && ./gradlew testDebugUnitTest assembleDebug

# Web approval, privacy & self-hosted API tests/build
cd apps/web && npm install && node scripts/test-server-logic.mjs && npm run build
```

Server deployment environment variables (`apps/web/deploy/.env`, names only): `APP_SECRET`, `RESEND_API_KEY`, `MAIL_FROM`.

```
apps/ios/         SwiftUI Liquid Glass app, Packages/KiraKanitCore, Tests & UITests
apps/android/     Jetpack Compose M3 Expressive app, core/integrity, core/designsystem
apps/web/         Next.js 16 self-hosted SQLite API, /onay/[token], /dogrula/[manifest], /gizlilik, Docker config
shared/           tokens.json, strings/{tr,en}.json, fixtures/integrity/vectors.json, fonts/
tools/            gen-tokens.mjs, gen-strings.mjs, validate-integrity.mjs
docs/             design-handoff/, legal/, store/, faz-0-spike-raporu.md, media/
```

<div align="center">
<br>
<a href="https://github.com/kutluhangil"><img src="docs/media/signature.svg" width="100%" alt="Built by kutluhangil"></a>
<sub>All rights reserved · KiraKanıt is a timestamped documentation tool, not legal advice or an e-signature service · apartment names and hashes in the banner are invented.</sub>
</div>
