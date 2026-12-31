import type { OpeningCopy } from "@/components/Opening";
import type { Lang } from "@/lib/lang";

export const SITE_URL = process.env.NEXT_PUBLIC_SITE_URL ?? "https://kirakanit.kutluhangil.dev";
export const SUPPORT_EMAIL = "destek@kutluhangil.dev";

export const PATHS = {
  tr: { home: "/", privacy: "/gizlilik", terms: "/kosullar", demo: "/onay/demo?lang=tr" },
  en: { home: "/en", privacy: "/en/privacy", terms: "/en/terms", demo: "/onay/demo?lang=en" },
} as const;

interface SiteCopy {
  metaTitle: string;
  metaDescription: string;
  opening: OpeningCopy;
  essay: {
    title: string;
    paragraphs: string[];
    slider: string;
    start: string;
    end: string;
    modelLabel: string;
  };
  steps: { title: string; items: Array<{ title: string; body: string; image: string; alt: string }> };
  fingerprint: {
    title: string;
    body: string;
    field: string;
    unit: string;
    original: string;
    match: string;
    differs: string;
    result: string;
    qr: string;
  };
  facts: { title: string; items: Array<{ title: string; body: string }> };
  closing: { title: string; body: string };
  footer: { privacy: string; terms: string; support: string; other: string; nav: string };
}

export const SITE: Record<Lang, SiteCopy> = {
  tr: {
    metaTitle: "KiraKanıt: İki tarafın onayladığı kira teslim tutanağı",
    metaDescription:
      "Kiralık eve girerken ve çıkarken odaları fotoğrafla, iki taraf onaylasın, tutanak kilitlensin. Türkçe PDF, parmak izi ve giriş çıkış karşılaştırması.",
    opening: {
      title: "Evin ilk hâli elinde kalsın.",
      body: "Kiralık eve girerken ve çıkarken odaları fotoğrafla. İki taraf onaylasın, tutanak kilitlensin.",
      cta: "Örnek tutanağı incele",
      demoHref: PATHS.tr.demo,
      stores: "iPhone ve Android uygulaması yakında mağazalarda.",
      skip: "Filmi geç",
      replay: "Filmi yeniden oynat",
      roofOpen: "Çatıyı aç",
      roofClose: "Çatıyı kapat",
      modelLabel: "Bir kiralık evin üç boyutlu maketi. Döndürmek için sürükle.",
      film: {
        sign: { wide: ["KİRALIK"], tall: ["Kİ", "RA", "LIK"] },
        rooms: [
          { word: "Salon", kind: "salon" },
          { word: "Mutfak", kind: "mutfak" },
          { word: "Banyo", kind: "banyo" },
          { word: "Yatak", kind: "yatak" },
          { word: "Balkon", kind: "balkon" },
          { word: "Çocuk", kind: "yatak2" },
        ],
        before: ["Girerken", "her şey", "yerindeydi."],
        after: ["Çıkarken", "kim", "hatırlıyor?"],
        question: ["Depozito", "kimde", "kalacak?"],
        approved: "İki taraf onayladı",
      },
    },
    essay: {
      title: "Depozito neden hep son gün konuşulur?",
      paragraphs: [
        "Eve girdiğin gün kimse duvarlara bakmaz. Anahtar alınır, koliler taşınır, parkedeki çizik bir ara söylenir ve unutulur. O çizik iki yıl sonra yeniden karşına çıkar, bu kez bir hesapla birlikte.",
        "O gün iki taraf da hatırladığını anlatır. Kiracı çiziğin hep orada olduğunu söyler, ev sahibi evi temiz teslim ettiğini. İkisi de dürüst olabilir. Hafıza, bir parkenin iki yıl önceki hâlini saklayacak kadar iyi çalışmaz.",
        "KiraKanıt bu konuşmayı ilk güne taşır. Kapıdan girersin, uygulama seni oda oda gezdirir: genel açı, duvarlar, zemin, tavan, kapılar, cihazlar. Çiziği görünce fotoğrafın üstünde işaretlersin. Çektiğin her oda, ekrandaki maketin bir odasını ayağa kaldırır.",
        "Sonra karşı taraf bakar. Uygulama kurması gerekmez. Gelen bağlantıyı açar, e-postasına düşen kodla onaylar ya da itirazını yazar. İki onay tamamlanınca maketin çatısı kapanır ve o sürüm kilitlenir.",
        "Çıkış günü kamera, girişte çektiğin fotoğrafı silik bir kılavuz olarak gösterir. Aynı yerden, aynı açıdan çekersin. Eski çizik girişte vardı diye durur, duvardaki yeni çatlak yeni diye ayrılır. Konuşma artık hafızaya değil, aynı duvarın iki fotoğrafına dayanır.",
      ],
      slider: "Girişten çıkışa",
      start: "Giriş",
      end: "Çıkış",
      modelLabel: "Bir salonun köşesi. Girişte eşyalı ve parkede eski bir çizik var; çıkışta eşyalar gitmiş, duvarda yeni bir çatlak oluşmuş.",
    },
    steps: {
      title: "Üç adımda teslim",
      items: [
        {
          title: "Oda oda çek",
          body: "Ev tipini seç, odalar hazır gelsin. Fotoğrafları, hasar notlarını, sayaçları ve anahtarları gir.",
          image: "/ekranlar/tr-cek.webp",
          alt: "Tutanak ekranı: evin maketi ve çekilen odalar",
        },
        {
          title: "Birlikte onayla",
          body: "Telefonu elden ele verin ya da karşı tarafa bağlantı gönder. İki onayla tutanak kilitlenir.",
          image: "/ekranlar/tr-onayla.webp",
          alt: "Onay ekranı: iki taraf onayladı, maketin çatısı kapandı",
        },
        {
          title: "Çıkışta karşılaştır",
          body: "Aynı açıları yeniden çek. Girişte olan hasar ile yeni olan yan yana ayrılsın.",
          image: "/ekranlar/tr-karsilastir.webp",
          alt: "Karşılaştırma ekranı: salonun giriş ve çıkıştaki hâli",
        },
      ],
    },
    fingerprint: {
      title: "Bir rakam değişirse parmak izi tutmaz",
      body: "Her fotoğrafın ve tutanağın kendisinin SHA-256 parmak izi hesaplanır. Aşağıdaki sayacı değiştir, parmak izinin nasıl bambaşka olduğunu gör.",
      field: "Elektrik sayacı",
      unit: "kWh",
      original: "14820",
      match: "Parmak izi tutuyor",
      differs: "Parmak izi tutmuyor",
      result: "Parmak izi",
      qr: "PDF tutanaktaki QR kod, bu parmak izini sunucudaki kayıtla karşılaştırır. Bunu uygulaması olmayan biri de yapabilir.",
    },
    facts: {
      title: "Bilmen gerekenler",
      items: [
        {
          title: "Mahkemede ne işe yarar?",
          body: "Noter tasdiki değildir, 5070 sayılı Kanun kapsamında e-imza ya da zaman damgası sayılmaz. Takdiri delil olarak değerlendirilebilecek tarihli bir durum kaydıdır; kararı mahkeme verir. İstersen PDF'i yazdırıp ıslak imza da atabilirsiniz.",
        },
        {
          title: "Fotoğraflar nerede durur?",
          body: "Giriş yapmadan kullanırsan yalnız telefonunda. Bağlantıyla onay için hesap açtığında Türkiye'deki sunucumuzda da saklanır. Hesabını uygulamadan sildiğinde sunucudaki kayıtlar da silinir.",
        },
        {
          title: "Ücretli mi?",
          body: "İlk iki oda ücretsiz. Bütün ev, PDF, bağlantıyla onay ve karşılaştırma için Tutanak Paketi bir kez alınır. Abonelik yoktur.",
        },
        {
          title: "Karşı taraf uygulamayı kurmak zorunda mı?",
          body: "Hayır. Bağlantıyı tarayıcıda açar, tutanağı inceler ve e-postasına gelen kodla yanıtlar.",
        },
      ],
    },
    closing: { title: "Karşı tarafın ne göreceğine bak", body: "Örnek tutanağı aç, onayla ve çatının kapanmasını izle." },
    footer: { privacy: "Gizlilik ve KVKK", terms: "Kullanım koşulları", support: "Destek", other: "English", nav: "Site bağlantıları" },
  },
  en: {
    metaTitle: "KiraKanıt: A rental handover report both sides approve",
    metaDescription:
      "Photograph the home when you move in and when you move out. Both sides approve and the report locks. PDF, fingerprints and a move-in to move-out comparison.",
    opening: {
      title: "Keep the home as it was on day one.",
      body: "Photograph a rented home when you move in and when you move out. Both sides approve, and the report locks.",
      cta: "Explore a sample report",
      demoHref: PATHS.en.demo,
      stores: "Coming soon for iPhone and Android.",
      skip: "Skip the film",
      replay: "Play the film again",
      roofOpen: "Open the roof",
      roofClose: "Close the roof",
      modelLabel: "A 3D paper model of a rented home. Drag to turn it.",
      film: {
        sign: { wide: ["TO LET"], tall: ["TO", "LET"] },
        rooms: [
          { word: "Living", kind: "salon" },
          { word: "Kitchen", kind: "mutfak" },
          { word: "Bath", kind: "banyo" },
          { word: "Bed", kind: "yatak" },
          { word: "Balcony", kind: "balkon" },
          { word: "Nursery", kind: "yatak2" },
        ],
        before: ["It was all fine", "when you", "moved in."],
        after: ["Who remembers", "when you", "move out?"],
        question: ["Who keeps", "the deposit?"],
        approved: "Both sides approved",
      },
    },
    essay: {
      title: "Why is the deposit always a last‑day argument?",
      paragraphs: [
        "Nobody looks at the walls on the day they move in. You take the keys, carry the boxes, mention the scratch on the floor and forget it. Two years later that scratch comes back, this time with a bill.",
        "On that day both sides tell what they remember. The tenant says the scratch was always there. The landlord says the home was handed over clean. Both may be honest. Memory is not good enough to hold on to a floor from two years ago.",
        "KiraKanıt moves that conversation to the first day. You walk in and the app takes you room by room: the wide view, walls, floor, ceiling, doors, appliances. When you see a scratch, you mark it on the photo. Every room you capture stands up in the paper model on your screen.",
        "Then the other side takes a look, with no app to install. They open the link, approve with a code sent to their email, or write what they object to. Once both approvals are in, the roof closes and that version locks.",
        "On moving day the camera shows your move-in photo as a faint guide, so you shoot from the same spot at the same angle. The old scratch stays marked as there at move-in. The new crack is marked as new. The conversation no longer rests on memory, but on two photos of the same wall.",
      ],
      slider: "From move-in to move-out",
      start: "Move-in",
      end: "Move-out",
      modelLabel: "A corner of a living room. At move-in it is furnished with an old scratch on the floor; at move-out it is empty and the wall has a new crack.",
    },
    steps: {
      title: "Handover in three steps",
      items: [
        {
          title: "Capture each room",
          body: "Pick the type of home and the rooms are ready. Add photos, damage notes, meters and keys.",
          image: "/ekranlar/en-capture.webp",
          alt: "Report screen: the model of the home and the captured rooms",
        },
        {
          title: "Approve together",
          body: "Pass the phone around or send the other side a link. With two approvals the report locks.",
          image: "/ekranlar/en-approve.webp",
          alt: "Approval screen: both sides approved and the roof is on",
        },
        {
          title: "Compare at move-out",
          body: "Shoot the same angles again. Damage that was there at move-in is kept apart from what is new.",
          image: "/ekranlar/en-compare.webp",
          alt: "Compare screen: the living room at move-in and move-out",
        },
      ],
    },
    fingerprint: {
      title: "Change one digit and the fingerprint no longer matches",
      body: "Every photo, and the report itself, gets a SHA-256 fingerprint. Change the meter below and watch the fingerprint turn into a completely different one.",
      field: "Electricity meter",
      unit: "kWh",
      original: "14820",
      match: "The fingerprint matches",
      differs: "The fingerprint does not match",
      result: "Fingerprint",
      qr: "The QR code in the PDF checks this fingerprint against the record on the server. Anyone can do that, with or without the app.",
    },
    facts: {
      title: "Good to know",
      items: [
        {
          title: "What is it worth in court?",
          body: "It is not notarised, and it is not a qualified e-signature or timestamp under Turkish Law No. 5070. It is a dated condition record that a court may weigh as evidence at its discretion. You can also print the PDF and sign it by hand.",
        },
        {
          title: "Where are my photos kept?",
          body: "Only on your phone while you use the app without an account. If you sign in for approval by link, they are also stored on our server in Türkiye. Deleting your account in the app also deletes the records on the server.",
        },
        {
          title: "Does it cost anything?",
          body: "The first two rooms are free. The whole home, the PDF, approval by link and the comparison come with the Report Pack, a one-time purchase. There is no subscription.",
        },
        {
          title: "Does the other side need the app?",
          body: "No. They open the link in a browser, review the report and answer with a code sent to their email.",
        },
      ],
    },
    closing: { title: "See what the other side sees", body: "Open the sample report, approve it and watch the roof close." },
    footer: { privacy: "Privacy policy", terms: "Terms of use", support: "Support", other: "Türkçe", nav: "Site links" },
  },
};
