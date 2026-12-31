# Gizlilik formları

Uygulama hesap açmadan kullanılırsa hiçbir kayıt cihazdan çıkmaz. Aşağıdakiler yalnız oturum açıldığında toplanır. Oturum açıkken fotoğraf ve videolar çekildikçe sunucuya yüklenir.

## App Store: App Privacy

Takip yok. Her veri türü: kimliğe bağlı, yalnız "App Functionality". `apps/ios/App/PrivacyInfo.xcprivacy` ile aynıdır.

| Tür | Ne |
|---|---|
| Name | Tutanaktaki tarafların adı |
| Email Address | Oturum ve onay kodu |
| Physical Address | Evin adresi |
| Photos or Videos | Oda çekimleri |
| Other User Content | Hasar notları, sayaçlar, depozito ve teslim bilgileri |
| User ID | Hesap kimliği |
| Coarse Location | "Konumdan doldur" ile yazılan il ve ilçe |

## Google Play: Data safety

- Veri toplanıyor: evet. Üçüncü tarafla paylaşılıyor: hayır (barındırma ve e-posta gönderimi hizmet sağlayıcıdır).
- Aktarımda şifreli: evet. Silme isteği: uygulama içinden (Ayarlar) ve `https://kirakanit.kutluhangil.dev/gizlilik` üzerinden.
- Bütün türler isteğe bağlı, amaç "App functionality".

| Kategori | Tür |
|---|---|
| Personal info | Name, Email address, User IDs, Address |
| Photos and videos | Photos, Videos |
| App activity | Other user-generated content |

Android konum istemez. Satın almayı Google Play işler, uygulama ödeme bilgisi görmez.

## Google Play: diğer beyanlar

| Form | Yanıt |
|---|---|
| Reklam | Yok |
| Uygulama erişimi | Giriş gerekmeden incelenir, bkz. `review-notes.md` |
| Hedef kitle | 18 yaş ve üstü |
| Haber, sağlık, finans, resmî kurum | Hayır |
| İçerik derecelendirme | Yardımcı uygulama; şiddet, cinsellik, kumar yok; kullanıcılar birbirleriyle sohbet etmez |
