import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  corsPreflightResponse,
  jsonResponse,
  randomTokenHex,
  sha256Hex,
} from "../_shared/integrity.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return corsPreflightResponse(req);
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405, req);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return jsonResponse({ error: "Unauthorized" }, 401, req);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const publicBaseUrl = Deno.env.get("KIRAKANIT_WEB_BASE_URL") ?? "https://kirakanit.kutluhangil.dev";

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user } } = await userClient.auth.getUser();
  if (!user) return jsonResponse({ error: "Unauthorized" }, 401, req);

  const { report_id, party_id, recipient_email, manifest_sha256 } = await req.json();
  if (!report_id || !manifest_sha256 || !/^[0-9a-f]{64}$/.test(manifest_sha256)) {
    return jsonResponse({ error: "Invalid report_id or manifest_sha256" }, 400, req);
  }

  // Verify ownership under user RLS
  const { data: report, error: reportErr } = await userClient
    .from("reports")
    .select("id, status")
    .eq("id", report_id)
    .single();

  if (reportErr || !report) return jsonResponse({ error: "Report not found" }, 404, req);
  if (report.status === "locked") return jsonResponse({ error: "Locked report cannot be re-sent" }, 409, req);

  const adminClient = createClient(supabaseUrl, serviceKey);
  const rawToken = randomTokenHex(24);
  const tokenHash = await sha256Hex(rawToken);
  const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString();

  await adminClient
    .from("reports")
    .update({ status: "sent", manifest_sha256 })
    .eq("id", report_id);

  const { error: inviteErr } = await adminClient.from("report_invites").insert({
    report_id,
    party_id: party_id ?? null,
    token_hash: tokenHash,
    recipient_email: recipient_email ?? null,
    expires_at: expiresAt,
  });

  if (inviteErr) return jsonResponse({ error: inviteErr.message }, 500, req);

  return jsonResponse(
    {
      share_url: `${publicBaseUrl}/onay/${rawToken}`,
      expires_at: expiresAt,
      manifest_sha256,
    },
    200,
    req
  );
});
