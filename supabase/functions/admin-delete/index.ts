// admin-delete v6 - same pattern as working library-access
import "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ ok: false, error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceKey) return json({ ok: false, error: "server_not_configured" }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData?.user) return json({ ok: false, error: "auth_required" }, 401);
  const userId = userData.user.id;

  const { data: profile } = await userClient
    .from("profiles")
    .select("role")
    .eq("id", userId)
    .maybeSingle();
  const role = profile?.role ?? "";
  if (role !== "admin" && role !== "superadmin") {
    return json({ ok: false, error: "forbidden" }, 403);
  }

  let body: { entity?: string; id?: string } = {};
  try { body = await req.json(); } catch { /* ignore */ }
  const entity = body.entity;
  const id = body.id;
  if (!entity || !id) return json({ ok: false, error: "entity_and_id_required" }, 400);

  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  let deleteError: unknown = null;

  if (entity === "student" || entity === "instructor") {
    const r1 = await admin.from("profiles").delete().eq("id", id);
    deleteError = r1.error;
    if (!deleteError) {
      const r2 = await admin.auth.admin.deleteUser(id);
      deleteError = r2.error;
    }
  } else if (entity === "course") {
    const r = await admin.from("courses").delete().eq("id", id);
    deleteError = r.error;
  } else if (entity === "medical_case") {
    const r = await admin.from("medical_cases").delete().eq("id", id);
    deleteError = r.error;
  } else if (entity === "payment_method") {
    const r = await admin.from("payment_methods").delete().eq("id", id);
    deleteError = r.error;
  } else if (entity === "payment_order") {
    const r = await admin.from("payment_orders").delete().eq("id", id);
    deleteError = r.error;
  } else if (entity === "community_post") {
    const r = await admin.from("community_posts").delete().eq("id", id);
    deleteError = r.error;
  } else {
    return json({ ok: false, error: "unknown_entity: " + entity }, 400);
  }

  if (deleteError) {
    const msg = deleteError instanceof Error ? deleteError.message :
      (typeof deleteError === "object" && deleteError !== null && "message" in deleteError)
        ? String((deleteError as { message: unknown }).message)
        : String(deleteError);
    return json({ ok: false, error: msg }, 500);
  }
  return json({ ok: true });
});
