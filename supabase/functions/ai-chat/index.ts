// ai-chat v7 - verify_jwt:true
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
    if (u.error || !u.data.user) return reply({ error: "auth_required" }, 401);
    var user = u.data.user;

    var t = await client.from("system_toggles").select("is_enabled").eq("key", "ai_enabled").maybeSingle();
    if (!t.data || !t.data.is_enabled) return reply({ error: "ai_disabled" }, 403);

    var admin = createClient(url, sKey, { auth: { persistSession: false } });
    var s = await admin.from("platform_settings").select("ai_api_key, ai_connected, ai_model").eq("id", 1).maybeSingle();
    var settings = s.data || {};
    if (!settings.ai_connected || !settings.ai_api_key) return reply({ error: "ai_not_connected" }, 503);

    var p = await client.from("profiles").select("role, subscription_tier").eq("id", user.id).maybeSingle();
    var prof = p.data || {};
    var isAdmin = prof.role === "admin" || prof.role === "superadmin";
    var isPremium = isAdmin || prof.subscription_tier === "premium" || prof.subscription_tier === "pro";
    var limit = isPremium ? 200 : 20;

    var today = new Date().toISOString().slice(0, 10);
    var ur = await admin.from("ai_daily_usage").select("messages_used").eq("user_id", user.id).eq("usage_date", today).maybeSingle();
    var used = (ur.data && ur.data.messages_used) || 0;
    if (used >= limit && !isAdmin) return reply({ error: "daily_limit_reached" }, 429);

    var bodyObj = {};
    try { bodyObj = await req.json(); } catch (_) {}
    var userMsg = (bodyObj.message || "").toString().trim();
    if (!userMsg) return reply({ error: "empty" }, 400);

    var history = Array.isArray(bodyObj.history) ? bodyObj.history.slice(-20) : [];
    var messages = [{ role: "system", content: "أنت مساعد طبي تعليمي لأكاديمية لمحة الطبية. أجب بالعربية بدقة ووضوح." }];
    for (var i = 0; i < history.length; i++) {
      messages.push({ role: (history[i].role || "user"), content: String(history[i].content || "") });
    }
    messages.push({ role: "user", content: userMsg });

    var replyText = "", tokens = 0;
    try {
      var r = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: { "Content-Type": "application/json", "Authorization": "Bearer " + settings.ai_api_key },
        body: JSON.stringify({ model: settings.ai_model || "grok-2-1212", messages: messages, temperature: 0.5, max_tokens: 1024 }),
      });
      if (!r.ok) { var tx = await r.text(); return reply({ error: "upstream", detail: tx.slice(0, 300) }, 502); }
      var d = await r.json();
      if (d.choices && d.choices[0]) replyText = d.choices[0].message.content || "";
      tokens = d.usage ? (d.usage.total_tokens || 0) : 0;
    } catch (err) {
      return reply({ error: "upstream", detail: err.message || String(err) }, 502);
    }

    await admin.from("ai_daily_usage").upsert({ user_id: user.id, usage_date: today, messages_used: used + 1, total_tokens: tokens }, { onConflict: "user_id,usage_date" });
    try { await admin.from("ai_usage_log").insert({ user_id: user.id, user_message: userMsg.slice(0, 2000), assistant_reply: replyText.slice(0, 4000), tokens_used: tokens }); } catch (_) {}

    return reply({ reply: replyText });
  } catch (e) {
    return reply({ error: "internal", detail: e.message || String(e) }, 500);
  }
});
