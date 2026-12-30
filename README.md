<div align="center">

<img src="docs/media/hero.svg" alt="KiraKanıt — room-by-room rental handover record with SHA-256 photo fingerprints, side-by-side move-in and move-out comparison, and dual-party locked approval" width="100%">

<p>
  <img alt="iOS" src="https://img.shields.io/badge/iOS%2026%2B-SwiftUI%20Liquid%20Glass-1d3b6e?style=for-the-badge&labelColor=0b121d">
  <img alt="Android" src="https://img.shields.io/badge/Android-Compose%20M3%20Expressive-c46a00?style=for-the-badge&labelColor=0b121d">
  <img alt="Web" src="https://img.shields.io/badge/Web%20Approval-Next.js%2016%20%C2%B7%20Supabase-1d3b6e?style=for-the-badge&labelColor=0b121d">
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
| **Guided 6-step room capture** | Default 9 areas (`Salon`, `Mutfak`, `Banyo`, `Yatak 1`, `Yatak 2`, `Balkon`, `Antre`, `WC`, `Sayaçlar`) plus custom rooms; real camera, ≤ 60 s video cap, and gallery picker on both platforms. |
| **Normalized damage markup** | Drag a circle directly on a photo with five severity levels (`Çizik`, `Kırık`, `Leke`, `Eksik`, `Çalışmıyor`) stored as `[0, 1]` coordinates so marks stay aligned across phone and foldable displays. |
| **Meter readings + OCR** | Electric (`kWh`), water (`m³`), and gas (`m³`) readings with on-device Vision OCR extraction on iOS and shared numeric parsing on Android, always confirmed by the user. |
| **On-device SHA-256 & manifest** | Original files are hashed before upload without recompression; all media entries sort deterministically into a single `manifest_sha256` bound to the approval record. |
| **Clock drift detection** | Compares `captured_at_device` with `received_at_server` and flags gaps over 5 minutes (`300 s`) directly in the PDF integrity appendix. |
| **No-app counterparty web approval** | `apps/web` (`/onay/[token]`) fetches 15-minute signed private-bucket URLs via Edge Function, verifies email with a 6-digit single-use OTP, records only the first two IP octets, and locks the report. |
| **Immutable locking & versioning** | Database trigger (`prevent_locked_report_mutation`) and local stores block edits once approved; modifications spawn `v+1` while retaining prior locked versions. |
| **Move-out comparison** | Clones the move-in room template, carries existing damages forward with a `Girişte vardı` badge, and pairs photos by `step_key` using a haptic drag slider on phones or crease-cleared side-by-side panes on foldables. |
| **Turkish PDF export** | Generates `KiraKanit_<il>_<tarih>_<giris\|cikis>_v<n>.pdf` with embedded `Source Serif 4` / `Inter` fonts, cover, rooms, damages, meters, fixtures, SHA-256 appendix, and legal disclaimer (150-photo benchmark: **3.89 MB**). |
| **Resumable background uploads** | Persistent upload queues on iOS (`URLSession` / `SupabaseStorageTransport`) and Android (`WorkManager` `CoroutineWorker` with Wi-Fi-only option) resume cleanly after disconnects without re-uploading completed files. |
| **Foldable & tabletop postures** | iOS `NavigationSplitView` on `.regular` width (`iPhone Duo` inner display); Android `WindowInfoTracker` `FoldingFeature` tabletop capture posture and 28 dp center crease clearance. |
| **Local-first & KVKK-ready** | Data stays on-device until the user shares or backs up; EU (Frankfurt) Supabase schema enables RLS on all 10 tables; in-app account/data deletion and `/gizlilik` policy included. Zero tracking, zero ads. |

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
  QUEUE --> STORAGE[(Supabase Private Bucket<br/>EU Frankfurt · RLS)]
  STORAGE --> SHARE[Edge Function: report-share<br/>hashed token + manifest_sha256]
  SHARE --> WEB[Next.js Web View<br/>kirakanit.kutluhangil.dev/onay/token]
  WEB --> OTP[Edge Function: report-otp<br/>6-digit email code]
  OTP --> APPROVE[Edge Function: report-approve<br/>IP prefix + lock report]
  LOCAL --> PDF[Turkish Tagged PDF<br/>CoreGraphics · PdfDocument]
```

<img src="docs/media/divider.svg" width="100%" alt="">

## Screens, routes & Edge Functions

| Surface | Path / Entry | Role |
|---|---|---|
| **iOS App** | `apps/ios/Features/` | `RootView` (TabView / `NavigationSplitView`), `ReportOverviewView`, `PropertyFormView`, `GuidedCaptureView`, `DamageAnnotationView`, `DamagesAndMetersView`, `ComparisonPaneView`, `ApprovalAndVersionSheet`, `PdfPreviewSheet`, `PaywallSheet` |
| **Android App** | `apps/android/app/` | `MainActivity` (adaptive rail / bottom bar + `FoldingFeature`), `PropertyFormScreen`, `GuidedCaptureScreen`, `DamageAnnotationScreen`, `DamagesAndMetersScreen`, `ApprovalAndVersionScreen`, `AndroidPdfReportExporter` (`FileProvider`) |
| **Web Approval** | `apps/web/src/app/` | `/` overview, `/health`, `/onay/[token]` live signed-URL review + email OTP approval via `/api/otp` & `/api/approve` (`/onay/demo` works offline), `/gizlilik` KVKK privacy & deletion notice |
| **Supabase** | `supabase/functions/` | `report-share`, `report-otp`, `report-approve`, `account-delete` + `0001_initial_schema.sql` (10 RLS tables, immutability trigger, private `report-media` bucket) |

<img src="docs/media/divider.svg" width="100%" alt="">

## Where it stands

| Layer | Status |
|---|---|
| Shared tokens, strings & 18 integrity vectors | Complete — generated cleanly for iOS and Android (`node tools/validate-integrity.mjs`) |
| iOS app (`KiraKanitCore`, `KiraKanitTests`, `KiraKanitUITests`) | Complete — Keychain Supabase Auth (Email OTP + Sign in with Apple), cloud sync & share link, StoreKit 2 paywall enforcement, clock-drift PDF note, district geocoding, 3 package tests, 8 app tests, and XCUITest passing on `iPhone Duo` |
| Android app (`:core:integrity`, `:app`, `WorkManager`, `FoldingFeature`) | Complete — multi-page photo/font PDF exporter, ML Kit meter OCR, ≤60 s video capture, Play Billing KTX, Supabase Auth/sync, real comparison/annotation bitmaps, unit tests and debug APK passing |
| Web approval & privacy app (`apps/web`) | Live — deployed on `macmini-server` via Docker + Cloudflare Tunnel at `https://kirakanit.kutluhangil.dev` (`/health`, `/gizlilik`, `/onay/[token]`) |
| Supabase EU Frankfurt (`rjwtpyvqhucvxyrzvwmm`) | Live — `0001_initial_schema.sql` applied and 4 Edge Functions deployed (`report-share`, `report-otp`, `report-approve`, `account-delete`) |
| Remaining external steps | Lawyer review of [tutanak-dili-taslak.md](docs/legal/tutanak-dili-taslak.md), setting `RESEND_API_KEY` secret in Supabase for live OTP mail delivery, and App Store / Play Console TL pricing + submission |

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

# Web approval & privacy app
cd apps/web && npm install && npm run build
```

Cloud deployment environment variables (names only): `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `NEXT_PUBLIC_SUPABASE_URL`, `KIRAKANIT_WEB_BASE_URL`, `RESEND_API_KEY`, `MAIL_FROM`.

```
apps/ios/         SwiftUI Liquid Glass app, Packages/KiraKanitCore, Tests & UITests
apps/android/     Jetpack Compose M3 Expressive app, core/integrity, core/designsystem
apps/web/         Next.js 16 counterparty approval (/onay/[token]), /gizlilik, Docker config
supabase/         0001_initial_schema.sql (10 RLS tables) & Edge Functions
shared/           tokens.json, strings/{tr,en}.json, fixtures/integrity/vectors.json, fonts/
tools/            gen-tokens.mjs, gen-strings.mjs, validate-integrity.mjs
docs/             design-handoff/, legal/, store/, faz-0-spike-raporu.md, media/
```

<div align="center">
<br>
<a href="https://github.com/kutluhangil"><img src="docs/media/signature.svg" width="100%" alt="Built by kutluhangil"></a>
<sub>All rights reserved · KiraKanıt is a timestamped documentation tool, not legal advice or an e-signature service · apartment names and hashes in the banner are invented.</sub>
</div>
