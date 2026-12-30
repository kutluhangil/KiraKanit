import crypto from "node:crypto";
import { getDb } from "./db";

export function sha256Hex(input: string | Buffer | Uint8Array): string {
  return crypto.createHash("sha256").update(input).digest("hex");
}

export function randomTokenHex(byteLength = 24): string {
  return crypto.randomBytes(byteLength).toString("hex");
}

export function randomOtp6(): string {
  return String(crypto.randomInt(0, 1_000_000)).padStart(6, "0");
}

export function extractIpPrefix(rawIp: string | null): string {
  const ip = (rawIp ?? "").split(",")[0].trim();
  if (/^\d{1,3}(\.\d{1,3}){3}$/.test(ip)) {
    const parts = ip.split(".");
    if (parts.every((p) => Number(p) >= 0 && Number(p) <= 255 && String(Number(p)) === p)) {
      return `${parts[0]}.${parts[1]}`;
    }
  }
  if (ip.includes(":")) {
    const parts = ip.split(":").filter((p) => p.length > 0);
    if (parts.length >= 2 && parts.every((p) => /^[0-9a-fA-F]{1,4}$/.test(p))) {
      return `${parts[0].toLowerCase()}:${parts[1].toLowerCase()}`;
    }
  }
  return "unknown";
}

function signingSecret(): string {
  return process.env.APP_SECRET || "dev-kirakanit-local-secret-change-in-prod";
}

export function signMediaUrl(mediaId: string, ttlSeconds = 900): string {
  const exp = Math.floor(Date.now() / 1000) + ttlSeconds;
  const sig = crypto
    .createHmac("sha256", signingSecret())
    .update(`${mediaId}:${exp}`)
    .digest("hex");
  return `/api/v1/media/${encodeURIComponent(mediaId)}?exp=${exp}&sig=${sig}`;
}

export function verifyMediaSignature(
  mediaId: string,
  expParam: string | null,
  sigParam: string | null
): boolean {
  if (!expParam || !sigParam) return false;
  const exp = Number(expParam);
  if (!Number.isFinite(exp) || exp < Math.floor(Date.now() / 1000)) return false;
  const expected = crypto
    .createHmac("sha256", signingSecret())
    .update(`${mediaId}:${exp}`)
    .digest("hex");
  const a = Buffer.from(sigParam, "utf8");
  const b = Buffer.from(expected, "utf8");
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

export interface AuthUser {
  userId: string;
  email: string;
}

export function authenticateRequest(req: Request): AuthUser | null {
  const authHeader = req.headers.get("authorization") ?? "";
  const match = authHeader.match(/^Bearer\s+(.+)$/i);
  if (!match) return null;
  const rawToken = match[1].trim();
  if (!rawToken) return null;

  const tokenHash = sha256Hex(rawToken);
  const db = getDb();
  const row = db
    .prepare(
      `SELECT s.user_id, s.expires_at, u.email
       FROM sessions s
       JOIN users u ON u.id = s.user_id
       WHERE s.token_hash = ?`
    )
    .get(tokenHash) as { user_id: string; expires_at: string; email: string | null } | undefined;

  if (!row) return null;
  if (new Date(row.expires_at).getTime() < Date.now()) {
    db.prepare("DELETE FROM sessions WHERE token_hash = ?").run(tokenHash);
    return null;
  }
  return { userId: row.user_id, email: row.email ?? "" };
}

export function issueSession(userId: string): { accessToken: string; expiresAt: string } {
  const rawToken = randomTokenHex(32);
  const tokenHash = sha256Hex(rawToken);
  const now = new Date();
  const expiresAt = new Date(now.getTime() + 90 * 24 * 60 * 60 * 1000).toISOString();
  const db = getDb();
  db.prepare(
    `INSERT INTO sessions (token_hash, user_id, expires_at, created_at)
     VALUES (?, ?, ?, ?)`
  ).run(tokenHash, userId, expiresAt, now.toISOString());
  return { accessToken: rawToken, expiresAt };
}

export async function verifyAppleIdentityToken(
  idToken: string
): Promise<{ sub: string; email?: string }> {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new Error("Geçersiz Apple kimlik jetonu.");
  const [headerB64, payloadB64, sigB64] = parts;
  const header = JSON.parse(Buffer.from(headerB64, "base64url").toString("utf8")) as {
    kid?: string;
    alg?: string;
  };
  const payload = JSON.parse(Buffer.from(payloadB64, "base64url").toString("utf8")) as {
    iss?: string;
    aud?: string;
    exp?: number;
    sub?: string;
    email?: string;
  };

  if (payload.iss !== "https://appleid.apple.com") {
    throw new Error("Geçersiz Apple iss değeri.");
  }
  const expectedAud = process.env.APPLE_BUNDLE_ID ?? "dev.kutluhangil.kirakanit";
  if (payload.aud !== expectedAud) {
    throw new Error("Geçersiz Apple aud değeri.");
  }
  if (!payload.exp || payload.exp * 1000 < Date.now()) {
    throw new Error("Apple oturum jetonunun süresi dolmuş.");
  }
  if (!payload.sub) {
    throw new Error("Apple kullanıcı kimliği eksik.");
  }

  const jwksRes = await fetch("https://appleid.apple.com/auth/keys", { cache: "no-store" });
  if (!jwksRes.ok) throw new Error("Apple anahtarları alınamadı.");
  const jwks = (await jwksRes.json()) as { keys: Array<Record<string, unknown>> };
  const jwk = jwks.keys.find((k) => k.kid === header.kid);
  if (!jwk) throw new Error("Eşleşen Apple genel anahtarı bulunamadı.");

  const pubKey = crypto.createPublicKey({ key: jwk as unknown as crypto.JsonWebKey, format: "jwk" });
  const verified = crypto.verify(
    "RSA-SHA256",
    Buffer.from(`${headerB64}.${payloadB64}`, "utf8"),
    pubKey,
    Buffer.from(sigB64, "base64url")
  );
  if (!verified) throw new Error("Apple jeton imzası doğrulanamadı.");

  return { sub: payload.sub, email: payload.email };
}

export async function sendOtpEmail(
  to: string,
  subject: string,
  text: string
): Promise<{ ok: boolean; status: number; error?: string }> {
  const resendKey = process.env.RESEND_API_KEY?.trim();
  if (!resendKey) {
    return {
      ok: false,
      status: 503,
      error: "E-posta gönderim anahtarı (RESEND_API_KEY) sunucuda henüz tanımlanmadı.",
    };
  }
  try {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${resendKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: process.env.MAIL_FROM ?? "KiraKanıt <onay@kutluhangil.dev>",
        to: [to],
        subject,
        text,
      }),
    });
    if (!res.ok) {
      return {
        ok: false,
        status: 502,
        error: "Doğrulama e-postası gönderilemedi. Lütfen tekrar deneyin.",
      };
    }
    return { ok: true, status: 200 };
  } catch {
    return {
      ok: false,
      status: 502,
      error: "E-posta servisine bağlanırken ağ hatası oluştu.",
    };
  }
}
