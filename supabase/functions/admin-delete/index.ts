// admin-delete v7 - SAFE: routes user deletion through admin_hard_delete_user RPC
// All other entity deletes still go through direct table.delete() with service role
// but STUDENT/INSTRUCTOR deletions MUST use the secure RPC that enforces blocker checks,
// permissions, audit logging, and self-delete prevention.
//
// SECURITY: Never bypass admin_hard_delete_user() for user deletions — it:
//   - Verifies is_admin() or staff_has_permission('manage_users')
//   - Blocks deletion when courses/certificates/payments/wallets exist
//   - Prevents self-deletion
//   - Writes audit log via write_audit()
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

// NOTE: Supabase Edge Runtime provides createClient as a global; same pattern
// used by the original v6 of this function. We just route student/instructor
// deletions through the safe RPC instead of direct table/auth deletes.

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

  // Use service-role client for all operations, but user deletions go through
  // the SECURITY DEFINER RPC (admin_hard_delete_user) which re-validates admin
  // privileges and checks for blocking relations server-side.
  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  let deleteError: unknown = null;

  if (entity === "student" || entity === "instructor") {
    // SAFE PATH: call the admin_hard_delete_user RPC.
    // The RPC: checks permissions, prevents self-delete, blocks when relations
    // (courses, certificates, payments, wallets, etc.) exist, cleans up
    // staff_members / instructor_wallets, writes audit, then deletes auth.users.
    // Pass p_confirm=true as required signature; RPC will still raise
    // 'blocked_by_relations:' when data prevents deletion.
    // Use the userClient (authenticated as the requesting admin) so auth.uid()
    // inside the RPC returns the actual caller (for self-delete check and
    // audit actor). The RPC is SECURITY DEFINER but it checks private.is_admin()
    // on the calling user so service_role isn't required for the RPC itself.
    const { error: rpcErr, data: rpcData } = await userClient.rpc(
      "admin_hard_delete_user",
      { p_user_id: id, p_confirm: true },
    );
    if (rpcErr) {
      deleteError = rpcErr;
    } else if (rpcData && rpcData.success === false) {
      deleteError = { message: rpcData.message ?? "rpc_returned_failure" };
    }
  } else if (entity === "course") {
    // NOTE: direct delete may cascade or fail FK; consider dedicated RPC later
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
  } else if (entity === "announcement") {
    const r = await admin.from("announcements").delete().eq("id", id);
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
