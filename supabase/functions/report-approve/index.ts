import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { extractIpPrefix, jsonResponse, sha256Hex } from "../_shared/integrity.ts";

Deno.serve(async (req) => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const admin = createClient(supabaseUrl, serviceKey);

  if (req.method === "GET") {
    const token = new URL(req.url).searchParams.get("token") ?? "";
    if (!token) return jsonResponse({ error: "Missing token" }, 400);

    const tokenHash = await sha256Hex(token);
    const { data: invite } = await admin
      .from("report_invites")
      .select("id, report_id, party_id, expires_at, used_at")
      .eq("token_hash", tokenHash)
      .single();

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return jsonResponse({ error: "Davet bağlantısı geçersiz veya süresi dolmuş." }, 404);
    }

    const { data: report } = await admin
      .from("reports")
      .select("id, kind, version, status, manifest_sha256, locked_at, key_count, fixtures_json, created_at, properties(label, address_text, city, floor_unit)")
      .eq("id", invite.report_id)
      .single();

    const { data: rooms } = await admin
      .from("rooms")
      .select("id, name, sort, media(id, step_key, kind, storage_path, sha256, captured_at_device, received_at_server, damages(id, shape, note, severity, existed_at_move_in))")
      .eq("report_id", invite.report_id)
      .order("sort");

    // Sign private bucket URLs (15 min TTL, per A6)
    const signedRooms = await Promise.all(
      (rooms ?? []).map(async (room: any) => ({
        ...room,
        media: await Promise.all(
          (room.media ?? []).map(async (m: any) => {
            const { data: signed } = await admin.storage
              .from("report-media")
              .createSignedUrl(m.storage_path, 900);
            return { ...m, signed_url: signed?.signedUrl ?? null };
          })
        ),
      }))
    );

    const { data: approvals } = await admin
      .from("approvals")
      .select("decision, note, verified_email, ip_prefix, manifest_sha256, decided_at")
      .eq("report_id", invite.report_id);

    return jsonResponse({ report, rooms: signedRooms, approvals: approvals ?? [] });
  }

  if (req.method === "POST") {
    const { token, email, otp, decision, note } = await req.json();
    if (!token || !email || !otp || !["approved", "disputed"].includes(decision)) {
      return jsonResponse({ error: "Eksik veya geçersiz onay bilgisi." }, 400);
    }
    if (decision === "disputed" && (!note || String(note).trim().length < 3)) {
      return jsonResponse({ error: "İtiraz için kısa bir açıklama gerekli." }, 400);
    }

    const tokenHash = await sha256Hex(token);
    const { data: invite } = await admin
      .from("report_invites")
      .select("id, report_id, party_id, otp_hash, otp_expires_at, expires_at")
      .eq("token_hash", tokenHash)
      .single();

    if (!invite || new Date(invite.expires_at).getTime() < Date.now()) {
      return jsonResponse({ error: "Davet geçersiz." }, 404);
    }

    const otpHash = await sha256Hex(`${email.trim().toLowerCase()}:${otp.trim()}`);
    if (!invite.otp_hash || invite.otp_hash !== otpHash || (invite.otp_expires_at && new Date(invite.otp_expires_at).getTime() < Date.now())) {
      return jsonResponse({ error: "Doğrulama kodu geçersiz veya süresi dolmuş." }, 403);
    }

    const { data: report } = await admin
      .from("reports")
      .select("id, status, manifest_sha256")
      .eq("id", invite.report_id)
      .single();

    if (!report || !report.manifest_sha256) {
      return jsonResponse({ error: "Tutanak manifest özeti eksik." }, 409);
    }
    if (report.status === "locked") {
      return jsonResponse({ error: "Bu tutanak zaten kilitlenmiş." }, 409);
    }

    const ipPrefix = extractIpPrefix(req.headers.get("cf-connecting-ip") ?? req.headers.get("x-forwarded-for"));
    const nowIso = new Date().toISOString();

    await admin.from("approvals").insert({
      report_id: report.id,
      party_id: invite.party_id,
      decision,
      note: decision === "disputed" ? String(note).trim() : null,
      verified_email: email.trim().toLowerCase(),
      ip_prefix: ipPrefix,
      manifest_sha256: report.manifest_sha256,
      decided_at: nowIso,
    });

    await admin
      .from("reports")
      .update(
        decision === "approved"
          ? { status: "locked", locked_at: nowIso }
          : { status: "disputed" }
      )
      .eq("id", report.id);

    await admin
      .from("report_invites")
      .update({ used_at: nowIso })
      .eq("id", invite.id);

    return jsonResponse({
      status: decision === "approved" ? "locked" : "disputed",
      manifest_sha256: report.manifest_sha256,
      ip_prefix: ipPrefix,
      decided_at: nowIso,
    });
  }

  return jsonResponse({ error: "Method not allowed" }, 405);
});
