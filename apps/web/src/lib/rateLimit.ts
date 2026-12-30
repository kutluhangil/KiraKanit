import { NextResponse } from "next/server";

interface Bucket {
  count: number;
  resetAt: number;
}

const buckets = new Map<string, Bucket>();

/**
 * Simple in-memory fixed-window rate limiter keyed by route + client IP.
 * Cleans expired entries opportunistically so memory stays bounded.
 */
export function checkRateLimit(
  key: string,
  maxRequests: number,
  windowMs: number
): { allowed: true } | { allowed: false; response: NextResponse } {
  const now = Date.now();
  if (buckets.size > 2000) {
    for (const [k, b] of buckets.entries()) {
      if (b.resetAt <= now) buckets.delete(k);
    }
  }
  const existing = buckets.get(key);
  if (!existing || existing.resetAt <= now) {
    buckets.set(key, { count: 1, resetAt: now + windowMs });
    return { allowed: true };
  }
  if (existing.count >= maxRequests) {
    const retrySec = Math.max(1, Math.ceil((existing.resetAt - now) / 1000));
    return {
      allowed: false,
      response: NextResponse.json(
        { error: `Çok fazla istek gönderildi. Lütfen ${retrySec} saniye sonra tekrar deneyin.` },
        { status: 429, headers: { "retry-after": String(retrySec) } }
      ),
    };
  }
  existing.count += 1;
  return { allowed: true };
}

export function clientIpKey(req: Request): string {
  const raw = req.headers.get("cf-connecting-ip") ?? req.headers.get("x-forwarded-for") ?? "local";
  return raw.split(",")[0].trim() || "local";
}
