# KiraKanıt — Tutanak Dili ve Hukuki Sınır Taslağı (Avukat İncelemesi İçin)

> **Durum:** Faz 0 ilk taslak. Yayın öncesinde Türkiye'de kira hukuku / bilişim hukuku alanında çalışan bir avukat tarafından gözden geçirilecektir.

## 1. Uygulamanın hukuki konumu (açık sınır)

KiraKanıt **nitelikli elektronik imza (5070 sayılı Kanun) üretmez**, **noter onaylı resmî belge oluşturmaz** ve **mahkeme nezdinde kesin geçerlilik garantisi vermez**.

Uygulama yalnızca tarafların taşınmazın teslim/tahliye anındaki fiilî durumunu:
- oda oda fotoğraf ve video ile kayıt altına almasını,
- her medya dosyasının çekim anındaki **SHA-256 parmak izini** ve **sunucu alış zaman damgasını** saklamasını,
- karşı tarafın doğrulanan e-posta adresi üzerinden tek kullanımlık kodla tutanağı inceleyip **"Onaylıyorum"** veya **"İtirazım var"** kaydı düşmesini,
- onay sonrasında tutanağın kilitlenmesini ve değişikliklerin yeni sürüm olarak saklanmasını

sağlayan **tarihli ve bütünlüğü doğrulanabilir dijital kayıt aracıdır**.

## 2. Hukuki dayanak çerçevesi (bilgilendirme amaçlı)

- **6098 sayılı Türk Borçlar Kanunu md. 316 (Özenle kullanma ve komşulara saygı gösterme borcu):** Kiracı kiralananı sözleşmeye uygun olarak özenle kullanmakla yükümlüdür.
- **6098 sayılı Türk Borçlar Kanunu md. 334 (Kiralananın geri verilmesi):** Kiracı kiralananı ne durumda teslim almışsa, kira sözleşmesinin bitiminde o durumda geri vermekle yükümlüdür. Sözleşmeye uygun kullanma dolayısıyla kiralananda meydana gelen **eskimelerden ve bozulmalardan (olağan yıpranma)** kiracı sorumlu değildir.
- **6100 sayılı Hukuk Muhakemeleri Kanunu md. 199 (Belge):** Fotoğraf, ses/görüntü kayıtları ve elektronik ortamdaki veriler HMK anlamında belge/delil niteliğinde değerlendirilebilir; takdir yetkisi mahkemeye aittir.

## 3. PDF tutanak standart metinleri

### 3.1 Kapak alt notu
> Bu belge, tarafların taşınmazın belirtilen tarihteki mevcut durumunu birlikte kayda geçirmesi amacıyla **KiraKanıt** uygulaması üzerinden hazırlanmıştır. Bu kayıt bir hukuki görüş, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza değildir; taraflarca uyuşmazlık halinde delil olarak sunulabilecek tarihli ve SHA-256 parmak iziyle bütünlüğü izlenebilir bir durum kaydıdır.

### 3.2 Taraf beyan metni (Giriş Tutanağı)
> Yukarıda adresi belirtilen taşınmazın, bu tutanakta yer alan oda fotoğrafları, hasar notları, sayaç endeksleri, demirbaş listesi ve anahtar adedi ile gösterilen mevcut durumda teslim edildiğini/alındığını inceledim.

### 3.3 Taraf beyan metni (Çıkış Tutanağı)
> Yukarıda adresi belirtilen taşınmazın tahliye anındaki mevcut durumunun, giriş tutanağındaki kayıtlarla karşılaştırmalı olarak bu belgede gösterildiğini inceledim. Girişte mevcut olduğu kayıtlı hasarlar ayrıca işaretlenmiştir.

### 3.4 Karşı taraf web onay metni
- **Onaylıyorum:** *"Bu tutanaktaki fotoğrafları, hasar notlarını, sayaç değerlerini ve parmak izi özetini (`manifest_sha256`) inceledim; mevcut durumu onaylıyorum."*
- **İtirazım var:** *"Bu tutanakta katılmadığım noktalar vardır; itiraz gerekçem aşağıda kayıtlıdır."*

### 3.5 Bütünlük ve saat sapması notu (PDF son sayfası)
- Her medya dosyası için: kısa kimlik, oda/adım, cihaz çekim zamanı, sunucu alış zamanı, SHA-256 parmak izinin ilk 16 karakteri (ve tam `manifest_sha256`).
- Cihaz saati ile sunucu alış saati arasında 5 dakikadan fazla fark tespit edilen medya varsa: *"Uyarı: Bu kayıtta cihaz saati ile sunucu alış zamanı arasında [X] dakika fark tespit edilmiştir; sunucu alış zamanı esas alınır."*

## 4. KVKK Aydınlatma Özeti (Taslak)

- **Veri sorumlusu:** Kutluhan Gül (KiraKanıt).
- **İşlenen veriler:** Taraf adları, rol bilgisi, davet/onay e-postası, taşınmaz adresi, ev içi oda fotoğrafları/videoları, sayaç değerleri, onay kaydındaki kısmi IP öneki (yalnız ilk iki oktet).
- **Yurt dışına aktarım (KVKK md. 9):** Bulut yedekleme ve web onay paylaşımı açıldığında veriler AB (Frankfurt) bölgesindeki Supabase altyapısında şifreli ve özel erişimli depolamada saklanır. Yedekleme/paylaşım açılmadan veriler yalnız kullanıcının cihazında tutulur.
- **Saklama ve silme:** Varsayılan saklama süresi çıkış tutanağından itibaren 3 yıldır; kullanıcı uygulama içinden veya web'den hesabını ve tüm kayıtlarını kalıcı olarak silebilir (30 gün içinde kalıcı imha).

## 5. Avukata sorulacak açık sorular

1. Kapak ve onay sayfasındaki "delil olarak sunulabilecek kayıt" ifadesi Tüketici Kanunu / yanıltıcı tanıtım açısından yeterince güvenli mi?
2. Karşı taraf doğrulamasında tek kullanımlık e-posta kodu + kısmi IP öneki + `manifest_sha256` kombinasyonu HMK md. 199 kapsamında takdiri delil gücü için yeterli mi, yoksa SMS OTP de gerekli mi?
3. v1.1'de planlanan RFC 3161 (Kamu SM / bağımsız TSA) zaman damgasının MVP'ye çekilmesi hukuken belirleyici bir fark yaratır mı?
4. "Çıkış tutanağı"nda "girişte vardı" işaretli hasarların otomatik taşınması için ek bir kabul ibaresi gerekir mi?
5. KVKK md. 9 kapsamında 2024 değişiklikleri (standart sözleşme / açık rıza) uyarınca AB sunucu aktarımı için hangi aydınlatma + onay kalıbı tercih edilmeli?
