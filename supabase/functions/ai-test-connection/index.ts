// ai-test-connection v7 - verify_jwt:true (Supabase auto-handles CORS preflight)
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
  // Even with verify_jwt:true we keep OPTIONS handler as safety net
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS });
  }
  try {
    var authH = req.headers.get("Authorization") || "";
    var apiKeyH = req.headers.get("apikey") || "";
    var url = Deno.env.get("SUPABASE_URL") || "";
    var sKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";

    var client = createClient(url, apiKeyH, { global: { headers: { Authorization: authH } } });
    var u = await client.auth.getUser();
    if (u.error || !u.data.user) return reply({ ok: false, message: "يجب تسجيل الدخول" }, 401);
    var user = u.data.user;

    var pq = await client.from("profiles").select("role").eq("id", user.id).maybeSingle();
    var role = (pq.data && pq.data.role) || "";
    if (role !== "admin" && role !== "superadmin") return reply({ ok: false, message: "للمديرين فقط" }, 403);

    var bodyObj = {};
    try { bodyObj = await req.json(); } catch (_) {}

    var admin = createClient(url, sKey, { auth: { persistSession: false } });
    var apiKey = (bodyObj.api_key || "").trim();

    if (apiKey) {
      await admin.from("platform_settings").update({
        ai_api_key: apiKey, ai_provider: "xai", ai_model: "grok-2-1212", updated_at: new Date().toISOString()
      }).eq("id", 1);
    } else {
      var sr = await admin.from("platform_settings").select("ai_api_key").eq("id", 1).maybeSingle();
      apiKey = ((sr.data && sr.data.ai_api_key) || "").toString().trim();
    }

    if (!apiKey) {
      await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
      return reply({ ok: false, message: "لا يوجد مفتاح محفوظ. الصق مفتاح xAI." });
    }
    if (apiKey.indexOf("xpl_") !== 0) {
      await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
      return reply({ ok: false, message: "المفتاح يجب ان يبدأ بـ xpl_" });
    }

    var ok = false;
    var model = "grok-2-1212";
    var message = "";

    try {
      var resp = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: { "Content-Type": "application/json", "Authorization": "Bearer " + apiKey },
        body: JSON.stringify({ model: "grok-2-1212", messages: [{ role: "user", content: "ping" }], max_tokens: 5, temperature: 0 }),
      });
      if (!resp.ok) {
        var t = await resp.text();
        message = "xAI error " + resp.status + ": " + t.slice(0, 300);
      } else {
        var d = await resp.json();
        if (d.model) model = d.model;
        ok = true;
      }
    } catch (err) {
      message = "xAI connection failed: " + (err.message || String(err));
    }

    await admin.from("platform_settings").update({ ai_connected: ok, ai_model: model, updated_at: new Date().toISOString() }).eq("id", 1);
    return ok ? reply({ ok: true, model: model, provider: "xai" }) : reply({ ok: false, message: message });
  } catch (e) {
    return reply({ ok: false, message: "internal: " + (e.message || String(e)) }, 500);
  }
});
