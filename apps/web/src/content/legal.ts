import type { Lang } from "@/lib/lang";

export interface LegalDocument {
  title: string;
  updated: string;
  intro: string;
  sections: Array<{ title: string; body: string[] }>;
}

export const PRIVACY: Record<Lang, LegalDocument> = {
  tr: {
    title: "Gizlilik ve KVKK aydınlatma metni",
    updated: "Son güncelleme: 31 Aralık 2026",
    intro:
      "KiraKanıt reklam göstermez, seni takip etmez, verini satmaz. Hesabına giriş yapmadığın sürece tutanakların yalnız cihazında durur.",
    sections: [
      {
        title: "Veri sorumlusu",
        body: ["6698 sayılı Kanun (KVKK) kapsamında veri sorumlusu Kutluhan Gül'dür. Gizlilik ve KVKK başvuruları için: destek@kutluhangil.dev"],
      },
      {
        title: "Cihazında kalan veriler",
        body: [
          "Fotoğraflar, videolar, hasar notları, sayaçlar, adres, taraf bilgileri ve yüz yüze verilen onaylar cihazına kaydedilir. Uygulama hesapsız çalışır.",
          "Kamera yalnız sen çekim yaparken, mikrofon yalnız video çekerken kullanılır. iPhone'da \"Konumumdan doldur\" düğmesine basarsan ilçe ve şehir adı bir kez alınır; koordinat saklanmaz. Android uygulaması konum istemez.",
        ],
      },
      {
        title: "Giriş yaptığında ve bağlantı gönderdiğinde işlenen veriler",
        body: [
          "Hesap yalnız bağlantıyla onay için gerekir ve e-posta adresinle açılır. Giriş yaptıktan sonra çektiğin fotoğraf ve videolar sunucumuza yüklenir. Onay bağlantısı gönderdiğinde o tutanağın notları, sayaçları, taraf bilgileri ve adresi de eklenir. Apple ile giriş yaparsan Apple'ın verdiği kullanıcı kimliği ve paylaşmayı seçtiğin e-posta adresi işlenir.",
          "Onaylayan ya da itiraz eden kişinin e-posta adresi, varsa itiraz notu, işlemin zamanı, tutanağın parmak izi ve IP adresinin yalnız ilk bölümü kaydedilir. Bağlantıyı gönderen kişi için de aynı kayıt tutulur.",
          "Bağlantı 7 gün geçerlidir. Bağlantıya sahip olan kişi tutanağı görebilir; onu yalnız ilgili kişiyle paylaş.",
        ],
      },
      {
        title: "Amaç ve hukuki sebep",
        body: [
          "Veriler tutanak ve onay hizmetini sunmak için (KVKK md. 5/2(c), sözleşmenin kurulması ve ifası) ve teslim anındaki durumu belgelemek için (KVKK md. 5/2(e), bir hakkın tesisi, kullanılması veya korunması) işlenir. Sunucuyu kötüye kullanıma karşı korumak için IP adresi kısa süreyle bellekte tutulur (KVKK md. 5/2(f), meşru menfaat).",
        ],
      },
      {
        title: "Verilerin saklandığı yer ve aktarım",
        body: [
          "Veritabanı ve dosyalar Türkiye'deki sunucumuzda durur. Fotoğraflar 15 dakika geçerli imzalı bağlantılarla açılır.",
          "İnternet trafiği Cloudflare ağından şifreli geçer. Doğrulama kodu e-postaları Resend üzerinden gönderilir; bu hizmete yalnız e-posta adresi ve kodu içeren ileti gider. Satın almalar Apple ya da Google tarafından yürütülür, kart bilgini görmeyiz. Bu sağlayıcıların yurt dışında sunucuları olabilir.",
        ],
      },
      {
        title: "Saklama ve silme",
        body: [
          "Uygulamadaki Ayarlar ekranından \"Hesabı ve tüm kayıtları sil\" dediğinde hesabın, sunucudaki tutanakların ve dosyaların silinir. Karşı tarafın o tutanaklardaki onay kaydı da birlikte silinir; gerekiyorsa önce PDF'i kaydet.",
          "Tek bir tutanağı cihazından silmek sunucudaki kopyasını silmez. O kopyanın silinmesi için destek@kutluhangil.dev adresine yaz.",
          "Cihazdaki tutanaklar için saklama süresini Ayarlar'dan sen seçersin. Süre dolunca uygulama silmeden önce sana sorar.",
          "Uygulamaya erişemiyorsan yine bu adrese yaz; silme isteğini en geç 30 gün içinde tamamlarız.",
        ],
      },
      {
        title: "Hakların",
        body: [
          "KVKK md. 11 uyarınca verinin işlenip işlenmediğini öğrenme, bilgi isteme, düzeltilmesini, silinmesini ya da yok edilmesini isteme, aktarıldığı kişileri bilme ve zararının giderilmesini talep etme hakkın var. Başvurunu e-postayla yap; en geç 30 gün içinde yanıtlarız. Yanıttan memnun kalmazsan Kişisel Verileri Koruma Kurulu'na şikâyet edebilirsin.",
          "Bir tutanakta adın geçiyorsa ama uygulamayı kullanmıyorsan aynı haklar senin için de geçerlidir.",
        ],
      },
      {
        title: "Bu site",
        body: ["Site çerez kullanmaz ve analiz aracı içermez. Açılış filminin yeniden oynamaması için tarayıcı sekmende tek bir işaret tutulur; sekmeyi kapatınca silinir."],
      },
    ],
  },
  en: {
    title: "Privacy policy",
    updated: "Last updated: 31 December 2026",
    intro:
      "KiraKanıt shows no ads, does not track you and does not sell your data. Your reports stay on your device unless you sign in to an account.",
    sections: [
      {
        title: "Who is responsible",
        body: ["The data controller under Turkish Law No. 6698 (KVKK) is Kutluhan Gül. For privacy requests write to destek@kutluhangil.dev"],
      },
      {
        title: "Data that stays on your device",
        body: [
          "Photos, videos, damage notes, meter readings, the address, the people in the report and approvals given in person are saved on your device. The app works without an account.",
          "The camera is used only while you capture, and the microphone only while you record video. On iPhone, if you tap \"Fill in from my location\", the name of the district and city is read once; coordinates are not stored. The Android app does not ask for location.",
        ],
      },
      {
        title: "Data processed when you sign in and send a link",
        body: [
          "An account is only needed for approval by link and is created with your email address. Photos and videos you take while signed in are uploaded to our server. When you send an approval link, the notes, meters, people and address of that report are added. If you sign in with Apple, we process the user identifier Apple provides and the email address you choose to share.",
          "For the person who approves or objects we record the email address, any objection, the time, the fingerprint of the report and only the first part of the IP address. The same record is kept for the person who sent the link.",
          "A link works for 7 days. Anyone who has it can see the report, so share it only with the person concerned.",
        ],
      },
      {
        title: "Purpose and legal basis",
        body: [
          "We process this data to provide the report and approval service (KVKK Art. 5/2(c), performance of a contract) and to document the condition at handover (KVKK Art. 5/2(e), establishing, exercising or protecting a right). IP addresses are held briefly in memory to protect the server from abuse (KVKK Art. 5/2(f), legitimate interest).",
        ],
      },
      {
        title: "Where data is kept and who handles it",
        body: [
          "The database and files are on our server in Türkiye. Photos open through signed links that expire after 15 minutes.",
          "Internet traffic passes through Cloudflare's network, encrypted. Verification codes are sent through Resend, which receives only the email address and the message with the code. Purchases are handled by Apple or Google; we never see your card. These providers may have servers outside Türkiye.",
        ],
      },
      {
        title: "Retention and deletion",
        body: [
          "\"Delete account and all records\" in Settings deletes your account, your reports and the files on the server. The other party's approvals in those reports are deleted with them, so save the PDF first if you need it.",
          "Deleting a single report on your device does not delete its copy on the server. Write to destek@kutluhangil.dev to have that copy deleted.",
          "You choose in Settings how long reports are kept on your device. When the time is up, the app asks before deleting.",
          "If you cannot open the app, write to the same address and we will complete the deletion within 30 days.",
        ],
      },
      {
        title: "Your rights",
        body: [
          "Under KVKK Art. 11 you can ask whether your data is processed, request information, ask for correction or deletion, learn who it was transferred to and claim compensation for damage. Write to us by email; we answer within 30 days. If you are not satisfied, you can complain to the Turkish Personal Data Protection Board.",
          "The same rights apply if your name is in a report and you do not use the app.",
        ],
      },
      {
        title: "This website",
        body: ["The site uses no cookies and no analytics. It keeps one marker in your browser tab so the opening film does not play again; it is gone when you close the tab."],
      },
    ],
  },
};

export const TERMS: Record<Lang, LegalDocument> = {
  tr: {
    title: "Kullanım koşulları",
    updated: "Son güncelleme: 31 Aralık 2026",
    intro: "KiraKanıt'ı kullanarak bu koşulları kabul edersin. Kısa tutmaya çalıştık.",
    sections: [
      {
        title: "KiraKanıt ne yapar?",
        body: ["Kiralık bir taşınmazın teslim anındaki durumunu fotoğraf, not ve sayaç değerleriyle kaydetmeni, tarafların bu kaydı onaylamasını ve PDF tutanak oluşturmanı sağlar."],
      },
      {
        title: "Hukuki sınır",
        body: [
          "KiraKanıt hukuki danışmanlık vermez, noter tasdiki yapmaz, 5070 sayılı Kanun kapsamında nitelikli elektronik imza ya da zaman damgası üretmez. Tutanak, takdiri delil olarak değerlendirilebilecek tarihli bir durum kaydıdır. Bir uyuşmazlıkta nasıl değerlendirileceğine mahkeme karar verir.",
        ],
      },
      {
        title: "Senin sorumlulukların",
        body: [
          "Tutanağa doğru bilgi yaz. Fotoğraf ve videoları tarafların bilgisi dâhilinde, yalnız taşınmazın durumunu belgelemek için çek. Başkalarının özel hayatını gösteren, hukuka aykırı ya da sahte içerik yükleme.",
          "Onay bağlantısını yalnız ilgili kişiye gönder. Bağlantıyı göndermekle o içeriği kendi adına onaylamış olursun.",
          "Önemli tutanakların PDF'ini ve arşivini sakla. Cihazındaki kayıtların yedeğinden sen sorumlusun.",
        ],
      },
      {
        title: "Satın alma",
        body: [
          "İlk iki oda ücretsizdir. Tutanak Paketi bir kez satın alınır, abonelik değildir ve kendiliğinden yenilenmez. Fiyat satın almadan önce uygulamada görünür. Ödeme ve iade, satın aldığın mağazanın (App Store ya da Google Play) kurallarına tabidir. Satın alımını aynı mağaza hesabıyla geri yükleyebilirsin.",
        ],
      },
      {
        title: "Hizmetin sürekliliği",
        body: [
          "Uygulamanın temel işlevleri internet olmadan çalışır. Bağlantıyla onay için sunucumuzun açık olması gerekir; bakım ya da arıza nedeniyle kısa kesintiler olabilir. Hizmeti kötüye kullanan hesapları kapatabiliriz.",
        ],
      },
      {
        title: "Sorumluluk",
        body: [
          "Taraflar arasındaki kira ilişkisinin tarafı değiliz ve bir uyuşmazlığın sonucunu garanti etmeyiz. Tüketici olarak kanundan doğan hakların saklıdır.",
        ],
      },
      {
        title: "Uygulama mağazaları",
        body: ["App Store'dan indirdiğin uygulama için Apple'ın standart son kullanıcı lisans sözleşmesi de geçerlidir. Bu koşulların tarafı Apple ya da Google değildir."],
      },
      {
        title: "Değişiklik, hukuk ve iletişim",
        body: ["Koşullar değişirse bu sayfayı ve tarihini güncelleriz. Türk hukuku uygulanır. Soruların için: destek@kutluhangil.dev"],
      },
    ],
  },
  en: {
    title: "Terms of use",
    updated: "Last updated: 31 December 2026",
    intro: "By using KiraKanıt you accept these terms. We have tried to keep them short.",
    sections: [
      {
        title: "What KiraKanıt does",
        body: ["It lets you record the condition of a rented home at handover with photos, notes and meter readings, have both sides approve that record and create a PDF report."],
      },
      {
        title: "Legal limits",
        body: [
          "KiraKanıt does not give legal advice, does not notarise documents and does not create a qualified electronic signature or timestamp under Turkish Law No. 5070. A report is a dated condition record that a court may weigh as evidence at its discretion. How it is judged in a dispute is up to the court.",
        ],
      },
      {
        title: "Your responsibilities",
        body: [
          "Enter accurate information. Take photos and videos with the knowledge of the people involved, and only to document the condition of the home. Do not upload unlawful or forged content, or content that exposes someone's private life.",
          "Send an approval link only to the person concerned. By sending it you approve that content on your own behalf.",
          "Keep the PDF and an archive of the reports that matter to you. You are responsible for backing up the records on your device.",
        ],
      },
      {
        title: "Purchases",
        body: [
          "The first two rooms are free. The Report Pack is a one-time purchase. It is not a subscription and does not renew. The price is shown in the app before you buy. Payment and refunds follow the rules of the store you bought from, the App Store or Google Play. You can restore the purchase with the same store account.",
        ],
      },
      {
        title: "Availability",
        body: [
          "The core of the app works offline. Approval by link needs our server, which may be briefly unavailable for maintenance or because of a fault. We may close accounts that abuse the service.",
        ],
      },
      {
        title: "Liability",
        body: ["We are not a party to the tenancy and do not guarantee the outcome of a dispute. Your statutory rights as a consumer are not affected."],
      },
      {
        title: "App stores",
        body: ["Apple's standard end user licence agreement also applies to the app you download from the App Store. Neither Apple nor Google is a party to these terms."],
      },
      {
        title: "Changes, law and contact",
        body: ["If these terms change we update this page and its date. Turkish law applies. Questions: destek@kutluhangil.dev"],
      },
    ],
  },
};
