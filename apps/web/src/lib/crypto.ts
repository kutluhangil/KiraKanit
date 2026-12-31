import crypto from "node:crypto";
import { cleanupExpiredAuthRecords, getDb } from "./db";
import type { Lang } from "./lang";

const STRICT_ID_RE = /^[a-zA-Z0-9_-]{1,64}$/;
const STRICT_EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const SAFE_MEDIA_FILENAME_RE = /^[a-zA-Z0-9_-]{1,120}\.(jpg|jpeg|png|webp|mp4|mov)$/i;

export function isValidId(value: unknown): value is string {
  return typeof value === "string" && STRICT_ID_RE.test(value);
}

export function isValidEmail(value: unknown): value is string {
  return typeof value === "string" && value.length <= 254 && STRICT_EMAIL_RE.test(value.trim());
}

export function isValidMediaFilename(value: unknown): value is string {
  return typeof value === "string" && SAFE_MEDIA_FILENAME_RE.test(value);
}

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

export function signingSecret(): string {
  const envSecret = process.env.APP_SECRET?.trim();
  if (envSecret && envSecret.length >= 32) {
    return envSecret;
  }
  if (process.env.NODE_ENV === "production") {
    throw new Error("APP_SECRET must be set to at least 32 characters in production.");
  }
  return "dev-kirakanit-local-secret-do-not-use-in-prod-32bytes";
}

export function hashOtp(scopeId: string, email: string, otp: string): string {
  return crypto
    .createHmac("sha256", signingSecret())
    .update(`${scopeId}:${email.trim().toLowerCase()}:${otp.trim()}`)
    .digest("hex");
}

export function verifyOtpHash(scopeId: string, email: string, otp: string, expectedHex: string): boolean {
  const candidate = hashOtp(scopeId, email, otp);
  const a = Buffer.from(candidate, "utf8");
  const b = Buffer.from(expectedHex, "utf8");
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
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

export function detectAllowedMediaMagic(header: Buffer): "image/jpeg" | "image/png" | "image/webp" | "video/mp4" | null {
  if (header.length < 12) return null;
  // JPEG: FF D8 FF
  if (header[0] === 0xff && header[1] === 0xd8 && header[2] === 0xff) return "image/jpeg";
  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    header[0] === 0x89 &&
    header[1] === 0x50 &&
    header[2] === 0x4e &&
    header[3] === 0x47 &&
    header[4] === 0x0d &&
    header[5] === 0x0a &&
    header[6] === 0x1a &&
    header[7] === 0x0a
  ) {
    return "image/png";
  }
  // WebP: RIFF....WEBP
  if (
    header.subarray(0, 4).toString("ascii") === "RIFF" &&
    header.subarray(8, 12).toString("ascii") === "WEBP"
  ) {
    return "image/webp";
  }
  // ISO BMFF (MP4 / MOV): ....ftyp
  if (header.subarray(4, 8).toString("ascii") === "ftyp") {
    return "video/mp4";
  }
  return null;
}

export interface AuthUser {
  userId: string;
  email: string;
  tokenHash: string;
}

export function authenticateRequest(req: Request): AuthUser | null {
  const authHeader = req.headers.get("authorization") ?? "";
  const match = authHeader.match(/^Bearer\s+(.+)$/i);
  if (!match) return null;
  const rawToken = match[1].trim();
  if (!rawToken || rawToken.length < 32 || rawToken.length > 256) return null;

  const tokenHash = sha256Hex(rawToken);
  const db = getDb();
  cleanupExpiredAuthRecords(db);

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
  return { userId: row.user_id, email: row.email ?? "", tokenHash };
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

let cachedAppleJwks: { fetchedAt: number; keys: Array<Record<string, unknown>> } | null = null;
const JWKS_TTL_MS = 60 * 60 * 1000;

async function fetchAppleJwks(forceRefresh = false): Promise<Array<Record<string, unknown>>> {
  const now = Date.now();
  if (!forceRefresh && cachedAppleJwks && now - cachedAppleJwks.fetchedAt < JWKS_TTL_MS) {
    return cachedAppleJwks.keys;
  }
  const jwksRes = await fetch("https://appleid.apple.com/auth/keys", {
    cache: "no-store",
    signal: AbortSignal.timeout(5000),
  });
  if (!jwksRes.ok) throw new Error("Apple anahtarları alınamadı.");
  const jwks = (await jwksRes.json()) as { keys?: Array<Record<string, unknown>> };
  if (!Array.isArray(jwks.keys)) throw new Error("Apple anahtar yanıtı geçersiz.");
  cachedAppleJwks = { fetchedAt: now, keys: jwks.keys };
  return jwks.keys;
}

export async function verifyAppleIdentityToken(
  idToken: string,
  rawNonce?: string
): Promise<{ sub: string; email?: string; emailVerified: boolean }> {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new Error("Geçersiz Apple kimlik jetonu.");
  const [headerB64, payloadB64, sigB64] = parts;
  const header = JSON.parse(Buffer.from(headerB64, "base64url").toString("utf8")) as {
    kid?: string;
    alg?: string;
  };
  if (header.alg !== "RS256" || !header.kid) {
    throw new Error("Desteklenmeyen Apple jeton algoritması.");
  }

  const payload = JSON.parse(Buffer.from(payloadB64, "base64url").toString("utf8")) as {
    iss?: string;
    aud?: string;
    exp?: number;
    sub?: string;
    email?: string;
    email_verified?: boolean | string;
    nonce?: string;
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
  if (rawNonce) {
    const expectedNonceHash = sha256Hex(rawNonce);
    if (!payload.nonce || (payload.nonce !== expectedNonceHash && payload.nonce !== rawNonce)) {
      throw new Error("Apple oturum nonce doğrulaması eşleşmedi.");
    }
  }

  let keys = await fetchAppleJwks(false);
  let jwk = keys.find((k) => k.kid === header.kid);
  if (!jwk) {
    keys = await fetchAppleJwks(true);
    jwk = keys.find((k) => k.kid === header.kid);
  }
  if (!jwk || jwk.kty !== "RSA") {
    throw new Error("Eşleşen Apple genel anahtarı bulunamadı.");
  }

  const pubKey = crypto.createPublicKey({ key: jwk as unknown as crypto.JsonWebKey, format: "jwk" });
  const verified = crypto.verify(
    "RSA-SHA256",
    Buffer.from(`${headerB64}.${payloadB64}`, "utf8"),
    pubKey,
    Buffer.from(sigB64, "base64url")
  );
  if (!verified) throw new Error("Apple jeton imzası doğrulanamadı.");

  const emailVerified = payload.email_verified === true || payload.email_verified === "true";
  return { sub: payload.sub, email: payload.email, emailVerified };
}

function makeAppleClientSecret(): string | null {
  const teamId = process.env.APPLE_TEAM_ID?.trim();
  const keyId = process.env.APPLE_KEY_ID?.trim();
  const privateKeyPem = process.env.APPLE_PRIVATE_KEY?.replace(/\\n/g, "\n").trim();
  const clientId = process.env.APPLE_BUNDLE_ID ?? "dev.kutluhangil.kirakanit";
  if (!teamId || !keyId || !privateKeyPem) return null;

  const now = Math.floor(Date.now() / 1000);
  const headerB64 = Buffer.from(JSON.stringify({ alg: "ES256", kid: keyId })).toString("base64url");
  const payloadB64 = Buffer.from(
    JSON.stringify({
      iss: teamId,
      iat: now,
      exp: now + 300,
      aud: "https://appleid.apple.com",
      sub: clientId,
    })
  ).toString("base64url");
  const sig = crypto.sign(
    "sha256",
    Buffer.from(`${headerB64}.${payloadB64}`),
    { key: privateKeyPem, dsaEncoding: "ieee-p1363" }
  );
  return `${headerB64}.${payloadB64}.${sig.toString("base64url")}`;
}

export async function exchangeAppleAuthorizationCode(authCode: string): Promise<string | null> {
  const clientSecret = makeAppleClientSecret();
  if (!clientSecret) return null;
  const clientId = process.env.APPLE_BUNDLE_ID ?? "dev.kutluhangil.kirakanit";
  try {
    const form = new URLSearchParams({
      client_id: clientId,
      client_secret: clientSecret,
      code: authCode,
      grant_type: "authorization_code",
    });
    const res = await fetch("https://appleid.apple.com/auth/token", {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: form.toString(),
      signal: AbortSignal.timeout(5000),
    });
    if (!res.ok) return null;
    const json = (await res.json()) as { refresh_token?: string };
    return json.refresh_token ?? null;
  } catch {
    return null;
  }
}

export async function revokeAppleRefreshToken(refreshToken: string): Promise<boolean> {
  const clientSecret = makeAppleClientSecret();
  if (!clientSecret) return false;
  const clientId = process.env.APPLE_BUNDLE_ID ?? "dev.kutluhangil.kirakanit";
  try {
    const form = new URLSearchParams({
      client_id: clientId,
      client_secret: clientSecret,
      token: refreshToken,
      token_type_hint: "refresh_token",
    });
    const res = await fetch("https://appleid.apple.com/auth/revoke", {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: form.toString(),
      signal: AbortSignal.timeout(5000),
    });
    return res.ok;
  } catch {
    return false;
  }
}

/** Emails a one-time code. Only the address and the code reach the mail service. */
export async function sendOtpEmail(
  to: string,
  otp: string,
  purpose: "sign-in" | "approval",
  lang: Lang
): Promise<{ ok: boolean; status: number }> {
  const resendKey = process.env.RESEND_API_KEY?.trim();
  if (!resendKey) return { ok: false, status: 503 };
  const [subject, text] = {
    tr: {
      "sign-in": ["KiraKanıt giriş kodun", `KiraKanıt giriş kodun: ${otp}\n\nKod 10 dakika geçerli. Sen istemediysen bu e-postayı yok say.`],
      approval: [
        "KiraKanıt onay kodun",
        `Kira teslim tutanağı için onay kodun: ${otp}\n\nKod 10 dakika geçerli. Tutanağı incelemediysen kodu kimseyle paylaşma.`,
      ],
    },
    en: {
      "sign-in": ["Your KiraKanıt sign-in code", `Your KiraKanıt sign-in code: ${otp}\n\nIt works for 10 minutes. If you did not ask for it, ignore this email.`],
      approval: [
        "Your KiraKanıt approval code",
        `Your approval code for the rental handover report: ${otp}\n\nIt works for 10 minutes. If you have not reviewed the report, do not share the code.`,
      ],
    },
  }[lang][purpose];
  try {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${resendKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from: process.env.MAIL_FROM ?? "KiraKanıt <onay@kutluhangil.dev>", to: [to], subject, text }),
      signal: AbortSignal.timeout(10000),
    });
    return res.ok ? { ok: true, status: 200 } : { ok: false, status: 502 };
  } catch {
    return { ok: false, status: 502 };
  }
}
