import { NextResponse } from "next/server";
import { langOf } from "./lang";

/** English for every message the API can answer with. The Turkish text is the key. */
const ENGLISH: Record<string, string> = {
  "Apple ile giriş doğrulanamadı.": "Sign in with Apple could not be verified.",
  "Apple kimlik jetonu eksik.": "The Apple identity token is missing.",
  "Aynı dosya adı farklı içerikle üzerine yazılamaz.": "A stored file cannot be replaced with different content.",
  "Bazı fotoğraflar sunucuda yok. Yeniden gönder.": "Some photos are not on the server. Send again.",
  "Boş medya gövdesi.": "The file is empty.",
  "Bu bütünlük özeti başka bir kilitli kayda ait.": "This fingerprint belongs to another locked report.",
  "Bu davet bağlantısı farklı bir e-posta adresine gönderilmiş.": "This link was sent to a different email address.",
  "Bu davet bağlantısı zaten kullanılmış.": "This link has already been used.",
  "Bu mülk başka bir hesaba ait.": "This home belongs to another account.",
  "Bu tutanak başka bir hesaba ait.": "This report belongs to another account.",
  "Bu tutanak zaten kilitlenmiş.": "This report is already locked.",
  "Davet bağlantısı geçersiz veya süresi dolmuş.": "This link is not valid or has expired.",
  "Davet bağlantısı oluşturulamadı.": "The link could not be created.",
  "Doğrulama e-postası gönderilemedi. Biraz sonra yeniden dene.": "The email could not be sent. Try again in a moment.",
  "Doğrulama kodu geçersiz veya süresi dolmuş. Yeni kod iste.": "The code is not valid or has expired. Request a new one.",
  "Doğrulama kodu gönderilemedi.": "The code could not be sent.",
  "Doğrulama kodu hatalı.": "The code is wrong.",
  "Doğrulama kodu zaten kullanılmış.": "The code has already been used.",
  "Doğrulama sırasında hata oluştu.": "The code could not be checked.",
  "Dosya diskte bulunamadı.": "The file was not found.",
  "E-posta ve 6 haneli doğrulama kodu gerekli.": "An email address and the 6-digit code are required.",
  "Eksik veya geçersiz onay bilgisi.": "The approval details are missing or not valid.",
  "Eksik veya geçersiz tutanak verisi.": "The report data is missing or not valid.",
  "Erişim reddedildi veya bağlantının süresi doldu.": "Access denied, or the link has expired.",
  "Geçerli bir e-posta adresi gir.": "Enter a valid email address.",
  "Geçersiz depolama yolu.": "The storage path is not valid.",
  "Geçersiz medya kimliği.": "The media ID is not valid.",
  "Geçersiz medya üst bilgisi veya dosya adı.": "The media headers or file name are not valid.",
  "Geçersiz tutanak kimliği.": "The report ID is not valid.",
  "Giriş kodu gönderilemedi.": "The sign-in code could not be sent.",
  "Hesap silme sırasında hata oluştu.": "The account could not be deleted.",
  "İtiraz için kısa bir açıklama gerekli.": "An objection needs a short explanation.",
  "Kayıt kimlik çakışması tespit edildi; yeni sürüm oluşturun.": "Record IDs clash. Open a new version.",
  "Kilitli tutanağa yeni medya yüklenemez.": "Nothing can be added to a locked report.",
  "Kilitli tutanak değiştirilemez; yeni sürüm oluşturun.": "A locked report cannot change. Open a new version.",
  "Kilitli tutanak yeniden gönderilemez.": "A locked report cannot be sent again.",
  "Medya boyutu geçersiz (en fazla 50 MB).": "The file is too large (50 MB at most).",
  "Medya bulunamadı.": "The media was not found.",
  "Medya kaydedilirken hata oluştu.": "The file could not be saved.",
  "Oda, taraf veya sayaç sayısı sınırını aşıyor.": "Too many rooms, people or meters.",
  "Onay kaydedilirken hata oluştu.": "The answer could not be saved.",
  "Senkronizasyon başarısız oldu.": "The report could not be sent.",
  "SHA-256 bütünlük doğrulaması eşleşmedi.": "The file does not match its fingerprint.",
  "Tutanak bulunamadı.": "The report was not found.",
  "Tutanak bu bağlantı gönderildikten sonra değişti. Gönderenden yeni bağlantı iste.":
    "The report changed after this link was sent. Ask the sender for a new link.",
  "Tutanak verisi çok büyük (en fazla 2 MB).": "The report data is too large (2 MB at most).",
  "Yalnızca JPEG, PNG, WebP veya MP4/MOV medya dosyaları kabul edilir.": "Only JPEG, PNG, WebP and MP4/MOV files are accepted.",
  "Yetkisiz istek.": "Sign in first.",
  "Çok fazla istek gönderildi. Biraz sonra yeniden dene.": "Too many requests. Try again in a moment.",
};

/** An error answer in the language of the person who asked. */
export function fail(req: Request, message: keyof typeof ENGLISH, status: number, extra: Record<string, unknown> = {}, headers?: HeadersInit) {
  const error = langOf(req.headers.get("accept-language")) === "en" ? (ENGLISH[message] ?? message) : message;
  return NextResponse.json({ error, ...extra }, { status, headers });
}
