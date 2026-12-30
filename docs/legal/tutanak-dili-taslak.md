# KiraKanıt — Tutanak Dili, Hukuki Sınırlar ve KVKK Aydınlatma Metni (v1.0)

> **Durum:** 30 Aralık 2026 itibarıyla 6098 sayılı TBK, 6100 sayılı HMK, 5070 sayılı Kanun, 6502 sayılı TKHK ve 6698 sayılı KVKK (2024 değişiklikleri) taranarak kesinleştirilmiş sürüm. Ayrıntılı mevzuat analizi: [hukuki-arastirma-ve-inceleme.md](./hukuki-arastirma-ve-inceleme.md).

## 1. Uygulamanın Hukuki Konumu (Açık Sınır)

KiraKanıt **nitelikli elektronik imza (5070 sayılı Kanun) üretmez**, **5070 sayılı Kanun anlamında yetkili ESHS zaman damgası sağlamaz**, **noter onaylı resmî belge oluşturmaz** ve **mahkemede kesin delil (senet) garantisi vermez**.

Uygulama; tarafların taşınmazın teslim/tahliye anındaki fiilî durumunu kendi bilgileri dâhilinde oda oda fotoğraf ve video ile kayda geçirmesini, her dosyanın **SHA-256 parmak izini** ve **sunucu alış zaman kaydını** saklamasını, karşı tarafın doğrulanan e-posta adresiyle **"Onaylıyorum"** veya **"İtirazım var"** kaydı düşmesini sağlayan **bütünlüğü doğrulanabilen tarihli durum kayıt aracıdır**.

## 2. İlgili Mevzuat Çerçevesi (Bilgilendirme Amaçlı)

- **6098 sayılı TBK md. 316 (Özenle kullanma borcu):** Kiracı kiralananı sözleşmeye uygun olarak özenle kullanmakla yükümlüdür.
- **6098 sayılı TBK md. 334 (Kiralananın geri verilmesi):** Kiracı, sözleşmeye uygun kullanma dolayısıyla kiralananda meydana gelen **eskimelerden ve bozulmalardan (olağan yıpranma)** sorumlu değildir.
- **6098 sayılı TBK md. 335 (Gözden geçirme ve bildirim):** Kiraya veren, geri verme sırasında taşınmazın durumunu gözden geçirmek ve kiracının sorumlu olduğu eksiklikleri **hemen yazılı olarak bildirmek** zorundadır.
- **6100 sayılı HMK md. 198, 199, 202, 205:** Fotoğraf, görüntü ve elektronik ortamdaki veriler **belge** niteliğindedir; mahkemece **takdiri delil** veya karşı taraftan sadır olduğu ölçüde **delil başlangıcı** olarak değerlendirilebilir. Takdir yetkisi mahkemeye aittir. Taraflar bu PDF çıktısını ayrıca ıslak imzayla imzalayarak yazılı belge (HMK md. 205/1) niteliğini güçlendirebilir. Uyuşmazlık hâlinde gecikmeden Sulh Hukuk Mahkemesi'nden **delil tespiti (HMK md. 400)** talep edilebilir.

## 3. PDF Tutanak Standart Metinleri

### 3.1 Kapak Alt Notu
> Bu belge, tarafların taşınmazın belirtilen tarihteki fiilî durumunu karşılıklı bilgi ve rızayla kayda geçirmesi amacıyla **KiraKanıt** üzerinden hazırlanmıştır. Bu kayıt bir hukuki görüş, noter tasdiki veya 5070 sayılı Kanun kapsamında nitelikli elektronik imza/zaman damgası değildir; HMK md. 199 kapsamında takdiri delil olarak sunulabilecek, SHA-256 parmak iziyle bütünlüğü doğrulanabilen tarihli bir durum kaydıdır.

### 3.2 Taraf Beyan Metni (Giriş Tutanağı)
> Yukarıda adresi belirtilen taşınmazın, bu tutanakta yer alan oda fotoğrafları, hasar notları, sayaç endeksleri, demirbaş listesi ve anahtar adedi ile gösterilen mevcut durumda teslim edildiğini/alındığını; tüm görsellerin taşınmazın teslim durumunu belgelemek amacıyla açıkça ve hukuka uygun biçimde çekildiğini inceledim.

### 3.3 Taraf Beyan Metni (Çıkış Tutanağı)
> Yukarıda adresi belirtilen taşınmazın tahliye anındaki mevcut durumunun, giriş tutanağındaki kayıtlarla karşılaştırmalı olarak bu belgede gösterildiğini inceledim. Giriş tutanağından aktarılan ve **"Girişte vardı"** olarak işaretlenen hasarların giriş kaydına dayandığını biliyorum; olağan kullanım yıpranması dışındaki iddialar için TBK md. 334–335 kapsamındaki yazılı bildirim hakları saklıdır.

### 3.4 Karşı Taraf Web Onay Metni
- **Onaylıyorum:** *"Bu tutanaktaki fotoğrafları, hasar notlarını, sayaç değerlerini ve parmak izi özetini (`manifest_sha256`) inceledim; belirtilen durum kaydını onaylıyorum."*
- **İtirazım var:** *"Bu tutanakta katılmadığım noktalar vardır; itiraz gerekçem aşağıda kayıtlıdır."*

### 3.5 Bütünlük, Saat Sapması ve İsteğe Bağlı Islak İmza Eki (PDF Son Sayfası)
- Her medya dosyası için: kısa kimlik, oda/adım, cihaz çekim zamanı, sunucu alış zaman kaydı, SHA-256 parmak izinin ilk 16 karakteri ve tam `manifest_sha256`.
- Cihaz saati ile sunucu alış zamanı arasında 5 dakikadan fazla fark varsa: *"Uyarı: Bu kayıtta cihaz saati ile sunucu alış zamanı arasında [X] dakika fark tespit edilmiştir; sunucu alış zaman kaydı esas alınır."*
- **İsteğe bağlı ıslak imza satırı:** Kiracı Ad Soyad / İmza · Kiraya Veren / Yetkili Ad Soyad / İmza · Tarih (PDF çıktısı alınarak yazılı belge gücünü artırmak isteyen taraflar için).

## 4. KVKK Aydınlatma Metni (6698 sayılı Kanun md. 10 & md. 11)

- **Veri Sorumlusu:** Kutluhan Gül (KiraKanıt) · İletişim ve KVKK başvuru adresi: `destek@kutluhangil.dev`.
- **İşlenen Kişisel Veriler:** Hesap e-postası, taraf adları ve rolleri, davet/onay e-postası, taşınmaz adresi, oda fotoğrafları/videoları, sayaç değerleri ve onay kaydındaki kısmi IP öneki (yalnız ilk iki oktet / IPv6 öneki).
- **İşleme Amaçları ve Hukuki Sebepler (KVKK md. 5/2):** Tutanak oluşturma, yedekleme ve iki taraflı onay hizmetinin sunulması (**md. 5/2(c)** sözleşmenin kurulması ve ifası) ile teslim/tahliye anındaki durumun belgelenmesi (**md. 5/2(e)** bir hakkın tesisi, kullanılması veya korunması için zorunluluk). Reklam, profilleme veya takip yapılmaz.
- **Veri Barındırma ve Aktarım:** Veriler varsayılan olarak kullanıcının cihazında saklanır. Bulut yedekleme veya web onay paylaşımı açıldığında veritabanı ve medya dosyaları **Türkiye'de barındırılan** KiraKanıt sunucusunda (`kirakanit.kutluhangil.dev`) erişim kontrollü ve 15 dakikalık imzalı bağlantılarla saklanır. Ağ güvenliği için Cloudflare şifreli tünel katmanı kullanılır (kalıcı depolama yapılmaz). Tek kullanımlık doğrulama kodu e-postalarının iletiminde yalnızca alıcı e-posta adresi ve 6 haneli doğrulama kodu geçici olarak e-posta iletim servisinden geçer; fotoğraf veya adres bilgisi e-posta sağlayıcısına gönderilmez.
- **Saklama Süresi ve İmha:** Varsayılan saklama süresi çıkış tutanağından itibaren 3 yıldır. Kullanıcı uygulama içinden (**Ayarlar > Hesabı ve yerel kayıtları sil**) hesabını ve sunucu verilerini anında silebilir veya `destek@kutluhangil.dev` adresine başvurarak en geç 30 gün içinde kalıcı silme talep edebilir.
- **İlgili Kişi Hakları (KVKK md. 11):** Verilerinizin işlenip işlenmediğini öğrenme, bilgi talep etme, işlenme amacını öğrenme, düzeltilmesini veya silinmesini/yok edilmesini isteme ve kanuna aykırı işleme hâlinde zararın giderilmesini talep etme haklarına sahipsiniz. Başvurularınız `destek@kutluhangil.dev` üzerinden en geç 30 gün içinde yanıtlanır.
