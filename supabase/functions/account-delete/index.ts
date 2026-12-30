import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsPreflightResponse, jsonResponse } from "../_shared/integrity.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return corsPreflightResponse(req);
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405, req);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return jsonResponse({ error: "Unauthorized" }, 401, req);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user } } = await userClient.auth.getUser();
  if (!user) return jsonResponse({ error: "Unauthorized" }, 401, req);

  const admin = createClient(supabaseUrl, serviceKey);

  // Remove user's private bucket files under <user.id>/
  const { data: folders } = await admin.storage.from("report-media").list(user.id);
  for (const entry of folders ?? []) {
    const prefix = `${user.id}/${entry.name}`;
    const { data: files } = await admin.storage.from("report-media").list(prefix);
    const paths = (files ?? []).map((f) => `${prefix}/${f.name}`);
    if (paths.length > 0) {
      await admin.storage.from("report-media").remove(paths);
    }
  }

  // Deleting auth user cascades properties -> reports -> rooms -> media -> damages/meters/approvals
  const { error } = await admin.auth.admin.deleteUser(user.id);
  if (error) {
    return jsonResponse({ error: error.message }, 500, req);
  }

  return jsonResponse({ deleted: true, deleted_at: new Date().toISOString() }, 200, req);
});
