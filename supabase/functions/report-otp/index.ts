import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  corsPreflightResponse,
  jsonResponse,
  sha256Hex,
} from "../_shared/integrity.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return corsPreflightResponse(req);
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405, req);

  const { token, email } = await req.json();
  if (!token || !email || !String(email).includes("@")) {
    return jsonResponse({ error: "Geçerli e-posta adresi gerekli." }, 400, req);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const admin = createClient(supabaseUrl, serviceKey);

  const tokenHash = await sha256Hex(String(token));
  const { data: invite } = await admin
    .from("report_invites")
    .select("id, expires_at")
    .eq("token_hash", tokenHash)
    .single();

  if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
    return jsonResponse({ error: "Davet geçersiz veya süresi dolmuş." }, 404, req);
  }

  const resendKey = Deno.env.get("RESEND_API_KEY");
  if (!resendKey) {
    return jsonResponse(
      { error: "E-posta doğrulama servisi henüz yapılandırılmadı." },
      503,
      req
    );
  }

  // 6-digit cryptographically random OTP
  const randomArr = new Uint32Array(1);
  crypto.getRandomValues(randomArr);
  const otp = String(randomArr[0] % 1_000_000).padStart(6, "0");
  const normalizedEmail = String(email).trim().toLowerCase();
  const otpHash = await sha256Hex(`${normalizedEmail}:${otp}`);
  const otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();

  await admin
    .from("report_invites")
    .update({ otp_hash: otpHash, otp_expires_at: otpExpiresAt, recipient_email: normalizedEmail })
    .eq("id", invite.id);

  const mailRes = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${resendKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: Deno.env.get("MAIL_FROM") ?? "KiraKanıt <onay@kutluhangil.dev>",
      to: [normalizedEmail],
      subject: "KiraKanıt · Tek Kullanımlık Onay Kodunuz",
      text: `Tutanak onay kodunuz: ${otp} (10 dakika geçerlidir).`,
    }),
  });

  if (!mailRes.ok) {
    return jsonResponse(
      { error: "Doğrulama e-postası gönderilemedi. Lütfen tekrar deneyin." },
      502,
      req
    );
  }

  return jsonResponse({ sent: true, expires_at: otpExpiresAt }, 200, req);
});
