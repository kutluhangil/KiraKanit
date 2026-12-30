import { NextRequest, NextResponse } from "next/server";

export async function POST(req: NextRequest) {
  const supabaseUrl = process.env.SUPABASE_URL ?? process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.SUPABASE_ANON_KEY ?? process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!supabaseUrl) {
    return NextResponse.json(
      { error: "Sunucu bağlantısı henüz yapılandırılmadı." },
      { status: 503 }
    );
  }

  try {
    const body = await req.json();
    const headers: Record<string, string> = { "content-type": "application/json" };
    if (anonKey) headers["apikey"] = anonKey;
    const cfIp = req.headers.get("cf-connecting-ip");
    const fwd = req.headers.get("x-forwarded-for");
    if (cfIp) headers["cf-connecting-ip"] = cfIp;
    if (fwd) headers["x-forwarded-for"] = fwd;

    const upstream = await fetch(`${supabaseUrl}/functions/v1/report-approve`, {
      method: "POST",
      headers,
      body: JSON.stringify(body),
      cache: "no-store",
    });
    const data = await upstream.json().catch(() => ({ error: "Sunucu yanıtı okunamadı." }));
    return NextResponse.json(data, { status: upstream.status });
  } catch {
    return NextResponse.json(
      { error: "Onay gönderilirken ağ hatası oluştu." },
      { status: 502 }
    );
  }
}
