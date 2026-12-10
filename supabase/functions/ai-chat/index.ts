// ai-chat v16 — ZERO imports (native Deno only).
// Uses Postgres RPCs (get_ai_config_for_request, record_ai_usage) for DB access.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function rpc(supabaseUrl, anonKey, authHeader, name, params) {
  const r = await fetch(supabaseUrl + "/rest/v1/rpc/" + name, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: authHeader,
      apikey: anonKey,
    },
    body: params ? JSON.stringify(params) : "{}",
  });
  const text = await r.text();
  let data = null;
  try { data = text ? JSON.parse(text) : null; } catch { data = text; }
  return { ok: r.ok, status: r.status, data };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!supabaseUrl || !anonKey) return json({ error: "server_not_configured" }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) return json({ error: "auth_required" }, 401);

  const cfgRes = await rpc(supabaseUrl, anonKey, authHeader, "get_ai_config_for_request", null);
  if (!cfgRes.ok || !cfgRes.data) return json({ error: "ai_not_available" }, 503);
  const cfg = cfgRes.data;
  if (!cfg.enabled || !cfg.connected || !cfg.api_key) return json({ error: "ai_not_connected" }, 503);

  let body = {};
  try { body = await req.json(); } catch {}
  const userMessage = String(body?.message ?? "").trim();
  if (!userMessage) return json({ error: "empty_message" }, 400);

  const history = Array.isArray(body?.history) ? body.history.slice(-20) : [];
  const messages = [
    { role: "system", content: "أنت مساعد طبي تعليمي لأكاديمية لمحة الطبية. أجب بالعربية بدقة ووضوح." },
  ];
  for (const h of history) messages.push({ role: h?.role ?? "user", content: String(h?.content ?? "") });
  messages.push({ role: "user", content: userMessage });

  let reply = "";
  let tokens = 0;
  try {
    const r = await fetch("https://api.x.ai/v1/chat/completions", {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: "Bearer " + cfg.api_key },
      body: JSON.stringify({
        model: cfg.model ?? "grok-2-1212",
        messages,
        temperature: 0.5,
        max_tokens: 1024,
      }),
    });
    const text = await r.text();
    if (!r.ok) {
      let detail = text.slice(0, 400);
      try {
        const err = JSON.parse(text);
        if (err?.error) detail = typeof err.error === "string" ? err.error : JSON.stringify(err.error);
      } catch {}
      return json({ error: "upstream", detail }, 502);
    }
    const d = JSON.parse(text);
    reply = d?.choices?.[0]?.message?.content ?? "";
    tokens = d?.usage?.total_tokens ?? 0;
  } catch (e) {
    return json({ error: "upstream", detail: e?.message || String(e) }, 502);
  }

  try {
    await rpc(supabaseUrl, anonKey, authHeader, "record_ai_usage", {
      p_messages_used: 1,
      p_tokens: tokens,
      p_user_msg: userMessage.slice(0, 2000),
      p_assistant_reply: reply.slice(0, 4000),
    });
  } catch {}

  return json({ reply, model: cfg.model ?? "grok-2-1212" });
});
