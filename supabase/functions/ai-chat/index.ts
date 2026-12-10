import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

var corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonReply(body, status) {
  status = status || 200;
  return new Response(JSON.stringify(body), {
    status: status,
    headers: Object.assign({}, corsHeaders, { "Content-Type": "application/json" }),
  });
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  try {
    var authHeader = req.headers.get("Authorization") || "";
    var apiKeyHeader = req.headers.get("apikey") || "";
    var url = Deno.env.get("SUPABASE_URL") || "";
    var serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    var client = createClient(url, apiKeyHeader, { global: { headers: { Authorization: authHeader } } });
    var ur = await client.auth.getUser();
    if (ur.error || !ur.data.user) return jsonReply({ error: "auth_required" }, 401);
    var user = ur.data.user;
    var tRes = await client.from("system_toggles").select("is_enabled").eq("key", "ai_enabled").maybeSingle();
    if (!tRes.data || !tRes.data.is_enabled) return jsonReply({ error: "ai_disabled" }, 403);
    var admin = createClient(url, serviceKey, { auth: { persistSession: false } });
    var sRes = await admin.from("platform_settings").select("ai_api_key, ai_connected, ai_model").eq("id", 1).maybeSingle();
    var s = sRes.data || {};
    if (!s.ai_connected || !s.ai_api_key) return jsonReply({ error: "ai_not_connected" }, 503);
    var pRes = await client.from("profiles").select("role, subscription_tier").eq("id", user.id).maybeSingle();
    var p = pRes.data || {};
    var isAdmin = p.role === "admin" || p.role === "superadmin";
    var isPremium = isAdmin || p.subscription_tier === "premium" || p.subscription_tier === "pro";
    var limit = isPremium ? 200 : 20;
    var today = new Date().toISOString().slice(0, 10);
    var uRes = await admin.from("ai_daily_usage").select("messages_used").eq("user_id", user.id).eq("usage_date", today).maybeSingle();
    var used = (uRes.data && uRes.data.messages_used) || 0;
    if (used >= limit && !isAdmin) return jsonReply({ error: "daily_limit_reached" }, 429);
    var bodyObj = {};
    try { bodyObj = await req.json(); } catch (_) {}
    var userMessage = (bodyObj.message || "").trim();
    if (!userMessage) return jsonReply({ error: "empty" }, 400);
    var history = Array.isArray(bodyObj.history) ? bodyObj.history.slice(-20) : [];
    var messages = [
      { role: "system", content: "أنت مساعد طبي تعليمي لأكاديمية لمحة الطبية. أجب بالعربية بدقة ووضوح." },
    ];
    for (var i = 0; i < history.length; i++) {
      messages.push({ role: history[i].role || "user", content: String(history[i].content || "") });
    }
    messages.push({ role: "user", content: userMessage });
    var reply = "", tokens = 0;
    try {
      var resp = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: { "Content-Type": "application/json", "Authorization": "Bearer " + s.ai_api_key },
        body: JSON.stringify({ model: s.ai_model || "grok-2-1212", messages: messages, temperature: 0.5, max_tokens: 1024 }),
      });
      if (!resp.ok) { var t = await resp.text(); return jsonReply({ error: "upstream", detail: t.slice(0, 300) }, 502); }
      var data = await resp.json();
      reply = data.choices && data.choices[0] ? (data.choices[0].message.content || "") : "";
      tokens = data.usage ? (data.usage.total_tokens || 0) : 0;
    } catch (e) {
      return jsonReply({ error: "upstream", detail: e.message || String(e) }, 502);
    }
    await admin.from("ai_daily_usage").upsert({
      user_id: user.id, usage_date: today, messages_used: used + 1, total_tokens: tokens,
    }, { onConflict: "user_id,usage_date" });
    try { await admin.from("ai_usage_log").insert({ user_id: user.id, user_message: userMessage.slice(0, 2000), assistant_reply: reply.slice(0, 4000), tokens_used: tokens }); } catch (_) {}
    return jsonReply({ reply: reply });
  } catch (e) {
    return jsonReply({ error: "internal", detail: e.message || String(e) }, 500);
  }
});
