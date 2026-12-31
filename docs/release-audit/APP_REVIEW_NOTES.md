# App Review Notes (English — Ready to Paste into App Store Connect)

Thank you for reviewing **KiraKanıt** (Turkish rental move-in / move-out property condition handover tool).

## Quick Review Walkthrough (No Login Required)
1. On first launch, the onboarding screen lets you either create a new property handover report from scratch (**"İlk giriş tutanağını oluştur"**) or immediately explore a full interactive sample property (**"Örnek tutanakla incele"** — *Kadıköy daire*, 7/9 rooms completed with damage notes, meter readings, and SHA-256 manifest).
2. You can test the 6-step guided room capture by tapping any room or the bottom-right camera button (supports live camera, ≤60s video, or Photo Library).
3. In the **Karşılaştır** (Compare) tab, tap **"Çıkış tutanağı başlat"** (Start move-out report) to see move-in damages carried forward with the **"Girişte vardı"** (Existed at move-in) badge and side-by-side comparison slider.
4. To inspect the generated Turkish PDF with embedded fonts, damage circles, SHA-256 appendix, optional wet-signature lines, and QR verification code, open **Ayarlar > Tutanak ve Satın Alma > PDF tutanak önizle ve dışa aktar**.
5. Counterparty no-app web approval demo (no credentials needed):
   - Approval page: `https://kirakanit.kutluhangil.dev/onay/demo` (enter any email and use demo OTP `123456`)
   - Independent SHA-256 verification page: `https://kirakanit.kutluhangil.dev/dogrula/demo`

## Cloud Account, Sign in with Apple & Account Deletion
- Local-first: Creating reports, capturing photos, annotating damages, reading meters, and exploring the demo work completely offline without signing in.
- Signing in (**Ayarlar > Bulut Hesabı**) via **Sign in with Apple** or **Email 6-digit OTP** is only needed when the user wants to upload a report and generate a live counterparty web approval link.
- In-app permanent account deletion is available at **Ayarlar > Gizlilik, Destek ve Hukuki Sınır > Hesabı ve tüm kayıtları kalıcı olarak sil**. It deletes the user's server database records, OTP logs, and uploaded media files atomically and revokes the Apple Sign-In token before clearing local data.

## In-App Purchase (StoreKit 2)
- Free tier: Drafting a report and capturing up to 2 rooms is free.
- Paid tier (v1.0): A single **Non-Consumable** one-time purchase (`dev.kutluhangil.kirakanit.report_pack`) unlocks unlimited rooms, full Turkish PDF export, counterparty web approval sharing, and move-out comparison. There are no auto-renewable subscriptions in v1.0.
- **Restore Purchases** is available both inside the paywall sheet and under **Ayarlar > Tutanak ve Satın Alma > Satın alımları geri yükle**.

## Permissions Used
- **Camera & Microphone:** Capturing room photos and optional ≤60s room videos with audio.
- **Photo Library:** Importing existing apartment photos or meter photos for on-device OCR.
- **Location (When In Use — Optional):** Never requested automatically. Only requested if the user explicitly taps **"Konumdan doldur"** inside the New Property form to fill the city/district field.

## Honest Legal Disclaimer
KiraKanıt does not provide legal advice, notarization, or a Law No. 5070 qualified electronic signature. It creates a timestamped, SHA-256 fingerprinted property condition record that parties can use as supporting documentation.

## Links & Contact
- Privacy Policy: `https://kirakanit.kutluhangil.dev/gizlilik`
- Support: `destek@kutluhangil.dev`
