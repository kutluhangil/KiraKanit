import { NextResponse } from "next/server";

interface Bucket {
  count: number;
  resetAt: number;
}

const MAX_BUCKETS = 10_000;
const SWEEP_INTERVAL_MS = 30_000;
const buckets = new Map<string, Bucket>();
let lastSweepAt = 0;

function evictIfNeeded(now: number) {
  if (now - lastSweepAt >= SWEEP_INTERVAL_MS && buckets.size > 500) {
    lastSweepAt = now;
    for (const [k, b] of buckets.entries()) {
      if (b.resetAt <= now) buckets.delete(k);
    }
  }
  while (buckets.size >= MAX_BUCKETS) {
    const oldestKey = buckets.keys().next().value;
    if (oldestKey === undefined) break;
    buckets.delete(oldestKey);
  }
}

/**
 * Bounded in-memory fixed-window rate limiter keyed by route + client IP.
 * Throttles expiration sweeps and enforces a hard cap so memory cannot grow unbounded.
 */
export function checkRateLimit(
  key: string,
  maxRequests: number,
  windowMs: number
): { allowed: true } | { allowed: false; response: NextResponse } {
  const now = Date.now();
  evictIfNeeded(now);

  const existing = buckets.get(key);
  if (!existing || existing.resetAt <= now) {
    buckets.delete(key);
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
  const cfIp = req.headers.get("cf-connecting-ip")?.trim();
  if (cfIp) return cfIp;
  if (process.env.NODE_ENV !== "production") {
    const xff = req.headers.get("x-forwarded-for");
    if (xff) return xff.split(",")[0].trim() || "local";
  }
  return "unknown-ip";
}
