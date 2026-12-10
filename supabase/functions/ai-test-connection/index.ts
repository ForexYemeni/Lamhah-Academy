import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonReply(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization") || "";
    const apiKeyHeader = req.headers.get("apikey") || "";
    const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";

    const client = createClient(supabaseUrl, apiKeyHeader, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: authErr } = await client.auth.getUser();
    if (authErr || !user) {
      return jsonReply({ ok: false, message: "يجب تسجيل الدخول" }, 401);
    }

    const { data: profile } = await client
      .from("profiles").select("role").eq("id", user.id).maybeSingle();
    const role = profile ? profile.role : "";
    if (role !== "admin" && role !== "superadmin") {
      return jsonReply({ ok: false, message: "للمديرين فقط" }, 403);
    }

    let body = {};
    try { body = await req.json(); } catch (_) {}

    const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });

    let apiKey = (body.api_key || "").trim();
    if (apiKey) {
      await admin.from("platform_settings").update({
        ai_api_key: apiKey,
        ai_provider: "xai",
        ai_model: "grok-2-1212",
        updated_at: new Date().toISOString(),
      }).eq("id", 1);
    } else {
      const { data: s } = await admin.from("platform_settings")
        .select("ai_api_key").eq("id", 1).maybeSingle();
      apiKey = (s && s.ai_api_key ? s.ai_api_key : "").trim();
    }

    if (!apiKey) {
      await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
      return jsonReply({ ok: false, message: "لا يوجد مفتاح محفوظ. الصق مفتاح xAI (يبدأ بـ xpl_)." });
    }

    if (!apiKey.startsWith("xpl_")) {
      await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
      return jsonReply({ ok: false, message: "المفتاح غير صالح - يجب أن يبدأ بـ xpl_" });
    }

    let model = "grok-2-1212";
    let ok = false;
    let message = "";

    try {
      const resp = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: { "Content-Type": "application/json", "Authorization": "Bearer " + apiKey },
        body: JSON.stringify({
          model: "grok-2-1212",
          messages: [{ role: "user", content: "ping" }],
          max_tokens: 5,
          temperature: 0,
        }),
      });
      if (!resp.ok) {
        const txt = await resp.text();
        let detail = txt.slice(0, 300);
        try { detail = JSON.parse(txt).error.message || detail; } catch (_) {}
        message = "xAI خطأ " + resp.status + ": " + detail;
      } else {
        const data = await resp.json();
        model = data.model || model;
        ok = true;
      }
    } catch (e) {
      message = "فشل الاتصال بـ xAI: " + (e.message || String(e));
    }

    await admin.from("platform_settings").update({
      ai_connected: ok, ai_model: model, updated_at: new Date().toISOString(),
    }).eq("id", 1);

    return jsonReply(ok ? { ok: true, model, provider: "xai" } : { ok: false, message });
  } catch (e) {
    return jsonReply({ ok: false, message: "خطأ داخلي: " + (e.message || String(e)) }, 500);
  }
});
