<div align="center">

<img src="docs/media/hero.svg" alt="KiraKanıt: a paper model of a rented home stands up room by room, two people approve, and the roof closes" width="100%">

<p>
  <img alt="iOS" src="https://img.shields.io/badge/iOS%2026%2B-SwiftUI-cf3d19?style=for-the-badge&labelColor=0c211d">
  <img alt="Android" src="https://img.shields.io/badge/Android%2010%2B-Jetpack%20Compose-e4572e?style=for-the-badge&labelColor=0c211d">
  <img alt="Web" src="https://img.shields.io/badge/Web%20%26%20API-Next.js%2016%20%C2%B7%20SQLite-f7db8c?style=for-the-badge&labelColor=0c211d">
  <img alt="Integrity" src="https://img.shields.io/badge/Every%20photo-SHA--256-bfd9d3?style=for-the-badge&labelColor=0c211d">
</p>

<p><em>Photograph a rental room by room at move-in, let the other side approve from a link without installing anything,<br>
and see what really changed at move-out.</em></p>

<p><a href="https://kirakanit.kutluhangil.dev/en"><b>kirakanit.kutluhangil.dev</b></a></p>

</div>

<img src="docs/media/divider.svg" width="100%" alt="">

## The problem it solves

In Türkiye, security deposit disputes usually come down to what the apartment looked like on day one. Under Turkish Code of Obligations (TBK) articles 316 and 334, normal wear and tear cannot be deducted from a deposit, while proving abnormal damage requires evidence — yet handover records are still handled on ad-hoc Word templates and scattered chat photos without timestamps or matching angles.

**KiraKanıt** turns move-in and move-out handovers into a structured, dual-approved record. Every room follows a 6-step guided shoot (`wide`, `walls`, `floor`, `ceiling`, `doors_windows`, `appliances`), every raw photo or ≤ 60 s video is fingerprinted on-device with SHA-256 before upload, and the counterparty reviews and approves or disputes via a web link using a single-use email code. Once approved, the report locks; any change opens version `v+1` while preserving the original locked version.

> **Honest legal boundary.** KiraKanıt does not produce a notarized deed or a Law No. 5070 qualified electronic signature, and does not promise court validity. It creates a timestamped, tamper-evident record with SHA-256 media fingerprints that either party can present as supporting evidence.

<img src="docs/media/divider.svg" width="100%" alt="">

## The home is the interface

The app draws the apartment as a paper model. A room you have not captured is a dashed outline; capture it and its walls and furniture stand up. When both sides approve, the roof comes down and that version locks. The same model, drawn from the same rules, is on iOS, Android and the website.

<table>
  <tr>
    <td width="33%"><img src="docs/store/screenshots/app-store/iphone-6.3/en/1-report.png" alt="The paper model of an apartment with one room still missing"></td>
    <td width="33%"><img src="docs/store/screenshots/app-store/iphone-6.3/en/3-damage.png" alt="A circle dragged over an old scratch on a photo"></td>
    <td width="33%"><img src="docs/store/screenshots/app-store/iphone-6.3/en/4-locked.png" alt="The model with its roof closed after two approvals"></td>
  </tr>
  <tr>
    <td align="center"><code>Report</code> the model and the next room</td>
    <td align="center"><code>Damage</code> circle, size and kind</td>
    <td align="center"><code>Approval</code> two approvals close the roof</td>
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
| **Turkish PDF export + QR verification** | One document with the cover, photos and damage circles, meters, handover details, approvals and the fingerprint appendix. The QR on the cover opens `/dogrula/<manifest_sha256>`, which compares the fingerprint with the record on the server. |
| **Resumable background uploads** | Persistent upload queues on iOS (`ServerMediaTransport`) and Android (`WorkManager` `CoroutineWorker` with Wi-Fi-only option) resume cleanly after disconnects with server-side SHA-256 verification. |
| **Large screens** | iOS switches to a sidebar on wide displays (iPad, the inner iPhone Duo screen); Android uses a rail on wide windows and keeps controls clear of a fold. |
| **Two languages** | Turkish and English in the apps, on the website and on the approval page. The PDF stays in Turkish. |
| **Free to start** | The first two rooms are free. The Report Pack, a one-time purchase, opens every room, the PDF, approval by link and comparison. There is no subscription. |
| **Local first, hosted in Türkiye** | Without an account nothing leaves the phone. After sign-in, photos are uploaded as they are taken to a self-hosted server in Türkiye (SQLite WAL and a private media folder). Deleting the account in the app deletes the server records and files. |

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
| **iOS app** | `apps/ios/Features/` | `RootView` (tabs or sidebar), `ReportOverviewView`, `RoomsView`, `RoomDetailView`, `GuidedCaptureView`, `DamageAnnotationView`, `DamageAndMetersViews`, `ComparisonView`, `ApprovalView`, `PdfExportSheet`, `SettingsView` |
| **Android app** | `apps/android/app/` | `RootScreen`, `OverviewScreen`, `RoomsScreen`, `RoomDetailScreen`, `CaptureScreen`, `DamagesMetersScreen`, `ComparisonScreen`, `ApprovalScreen`, `PdfScreen`, `SettingsScreen` |
| **Website** | `/`, `/en` | What the app does, with an opening film of the model |
| **Legal pages** | `/gizlilik`, `/kosullar`, `/en/privacy`, `/en/terms` | Privacy and terms in both languages |
| **Approval** | `/onay/[token]` | The other side reviews, approves with an emailed code or objects. Try `/onay/demo` |
| **Verification** | `/dogrula/[manifest]` | Checks a PDF fingerprint without showing personal data |
| **API** | `/api/otp`, `/api/approve`, `/api/v1/{auth,media,reports}/*`, `/health` | Rate limits, a five-try code lock, ownership checks, database triggers that refuse edits to a locked report |

<img src="docs/media/divider.svg" width="100%" alt="">

## Where it stands

| Part | Status |
|---|---|
| Website and API | Live at [kirakanit.kutluhangil.dev](https://kirakanit.kutluhangil.dev), on a home server behind Cloudflare Tunnel |
| iOS | 1.0.0 (1) uploaded to App Store Connect, not submitted for review yet |
| Android | Signed release bundle builds, not on Google Play yet |
| Tests | 24 iOS app and UI tests, 26 Android unit tests, 18 integrity vectors shared by Node, Swift and Kotlin, and an end-to-end run against the standalone web server |
| Not verified yet | A purchase in the App Store sandbox, camera and video on a physical phone, Sign in with Apple token revocation |

<img src="docs/media/divider.svg" width="100%" alt="">

## Türkçe özet

**KiraKanıt**, kiracı ve ev sahiplerinin eve girişte ve çıkışta taşınmazın durumunu oda oda fotoğraflayıp kayda geçirmesi için geliştirilmiş yerel iOS (SwiftUI), Android (Jetpack Compose) ve web onay uygulamasıdır. Her oda 6 adımlı rehberli çekimle kaydedilir; orijinal fotoğraf ve en fazla 60 saniyelik videolar sıkıştırılmadan cihazda SHA-256 ile damgalanır, hasar noktaları normalize koordinatla işaretlenir ve elektrik/su/doğalgaz sayaçları OCR destekli onaylanır. Karşı taraf uygulama indirmeden web bağlantısından tek kullanımlık e-posta koduyla tutanağı onaylar veya itiraz notu düşer; onaylanan sürüm kilitlenir ve değişiklik yeni sürüm (`v+1`) açar. Çıkış tutanağı girişteki hasarları "Girişte vardı" rozetiyle taşır, giriş ve çıkış fotoğraflarını yan yana karşılaştırır ve Türkçe PDF tutanak üretir.

<img src="docs/media/divider.svg" width="100%" alt="">

## Development

```sh
# Regenerate Swift & Kotlin design tokens and TR/EN string catalogs
node tools/gen-tokens.mjs
node tools/gen-strings.mjs

# App icons and store pictures
node tools/gen-icons.mjs
node tools/gen-store-images.mjs <folder with raw captures>
python3 tools/check-strings.py && python3 tools/check-store.py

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

Server deployment environment variables (`apps/web/deploy/.env`, names only): `APP_SECRET`, `RESEND_API_KEY`, `MAIL_FROM`; for Sign in with Apple revocation `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY`.

```
apps/ios/         SwiftUI app, Packages/KiraKanitCore, Tests & UITests
apps/android/     Jetpack Compose app, core/integrity, core/designsystem
apps/web/         Next.js 16 self-hosted SQLite API, the website, the approval page, Docker config
shared/           tokens.json, strings/{tr,en}.json, fixtures/integrity/vectors.json, fonts/
tools/            generators for tokens, strings, icons and store pictures; checks
docs/             design-handoff/, legal/, store/, faz-0-spike-raporu.md, media/
```

<div align="center">
<br>
<a href="https://github.com/kutluhangil"><img src="docs/media/signature.svg" width="100%" alt="Built by kutluhangil"></a>
<sub>All rights reserved · KiraKanıt is a timestamped documentation tool, not legal advice or an e-signature service · the home, names and hashes in the pictures are invented.</sub>
</div>
