// admin-delete v5 - verify_jwt:true
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.3";

var CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(body, status) {
  return new Response(JSON.stringify(body), {
    status: status || 200,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try {
    var authH = req.headers.get("Authorization") || "";
    var apiKeyH = req.headers.get("apikey") || "";
    var url = Deno.env.get("SUPABASE_URL") || "";
    var sKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";

    var client = createClient(url, apiKeyH, { global: { headers: { Authorization: authH } } });
    var u = await client.auth.getUser();
    if (u.error || !u.data.user) return reply({ ok: false, error: "auth_required" }, 401);
    var user = u.data.user;

    var p = await client.from("profiles").select("role").eq("id", user.id).maybeSingle();
    var role = (p.data && p.data.role) || "";
    if (role !== "admin" && role !== "superadmin") return reply({ ok: false, error: "forbidden" }, 403);

    var bodyObj = {};
    try { bodyObj = await req.json(); } catch (_) {}
    var entity = bodyObj.entity, id = bodyObj.id;
    if (!entity || !id) return reply({ ok: false, error: "entity and id required" }, 400);

    var admin = createClient(url, sKey, { auth: { persistSession: false } });
    var err = null;

    if (entity === "student" || entity === "instructor") {
      var r1 = await admin.from("profiles").delete().eq("id", id); err = r1.error;
      if (!err) { var r2 = await admin.auth.admin.deleteUser(id); err = r2.error; }
    } else if (entity === "course") { var r = await admin.from("courses").delete().eq("id", id); err = r.error; }
    else if (entity === "medical_case") { var r = await admin.from("medical_cases").delete().eq("id", id); err = r.error; }
    else if (entity === "payment_method") { var r = await admin.from("payment_methods").delete().eq("id", id); err = r.error; }
    else if (entity === "payment_order") { var r = await admin.from("payment_orders").delete().eq("id", id); err = r.error; }
    else if (entity === "community_post") { var r = await admin.from("community_posts").delete().eq("id", id); err = r.error; }
    else return reply({ ok: false, error: "unknown entity" }, 400);

    if (err) return reply({ ok: false, error: err.message || String(err) }, 500);
    return reply({ ok: true });
  } catch (e) {
    return reply({ ok: false, error: e.message || String(e) }, 500);
  }
});
