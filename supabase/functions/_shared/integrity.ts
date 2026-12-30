// Shared helpers for KiraKanit Supabase Edge Functions (Deno)

export async function sha256Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function extractIpPrefix(rawIp: string | null): string {
  const ip = (rawIp ?? "").split(",")[0].trim();
  if (/^\d{1,3}(\.\d{1,3}){3}$/.test(ip)) {
    const parts = ip.split(".");
    if (parts.every((p) => Number(p) >= 0 && Number(p) <= 255)) {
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

export function randomTokenHex(byteLength = 24): string {
  const bytes = new Uint8Array(byteLength);
  crypto.getRandomValues(bytes);
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function corsHeaders(req?: Request): Record<string, string> {
  const allowedBase = (Deno.env.get("KIRAKANIT_WEB_BASE_URL") ?? "https://kirakanit.kutluhangil.dev").replace(/\/$/, "");
  const origin = req?.headers.get("origin") ?? "";
  const allowedOrigin =
    origin === allowedBase || origin === "http://localhost:3000"
      ? origin
      : allowedBase;

  return {
    "access-control-allow-origin": allowedOrigin,
    "access-control-allow-methods": "GET, POST, OPTIONS",
    "access-control-allow-headers": "authorization, x-client-info, apikey, content-type",
    "vary": "Origin",
  };
}

export function corsPreflightResponse(req: Request): Response {
  return new Response(null, {
    status: 204,
    headers: corsHeaders(req),
  });
}

export function jsonResponse(body: unknown, status = 200, req?: Request): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      ...corsHeaders(req),
    },
  });
}
