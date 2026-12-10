// ai-chat v8 - same pattern as working library-access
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
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceKey) return json({ error: "server_not_configured" }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData?.user) return json({ error: "auth_required" }, 401);
  const userId = userData.user.id;

  // Check AI toggle
  const { data: toggle } = await userClient
    .from("system_toggles")
    .select("is_enabled")
    .eq("key", "ai_enabled")
    .maybeSingle();
  if (!toggle?.is_enabled) return json({ error: "ai_disabled" }, 403);

  // Get settings using service role
  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  const { data: settings } = await admin
    .from("platform_settings")
    .select("ai_api_key, ai_connected, ai_model")
    .eq("id", 1)
    .maybeSingle();
  if (!settings?.ai_connected || !settings.ai_api_key) {
    return json({ error: "ai_not_connected" }, 503);
  }

  // Get role
  const { data: profile } = await userClient
    .from("profiles")
    .select("role, subscription_tier")
    .eq("id", userId)
    .maybeSingle();
  const role = profile?.role ?? "student";
  const tier = profile?.subscription_tier ?? "";
  const isAdmin = role === "admin" || role === "superadmin";
  const isPremium = isAdmin || tier === "premium" || tier === "pro";
  const limit = isPremium ? 200 : 20;

  // Daily usage
  const today = new Date().toISOString().slice(0, 10);
  const { data: usageRow } = await admin
    .from("ai_daily_usage")
    .select("messages_used")
    .eq("user_id", userId)
    .eq("usage_date", today)
    .maybeSingle();
  const used = usageRow?.messages_used ?? 0;
  if (used >= limit && !isAdmin) return json({ error: "daily_limit_reached" }, 429);

  // Parse body
  let body: { message?: string; history?: Array<{ role?: string; content?: string }> } = {};
  try { body = await req.json(); } catch { /* ignore */ }
  const userMessage = (body.message ?? "").toString().trim();
  if (!userMessage) return json({ error: "empty" }, 400);

  const history = Array.isArray(body.history) ? body.history.slice(-20) : [];
  const messages: Array<{ role: string; content: string }> = [
    { role: "system", content: "أنت مساعد طبي تعليمي لأكاديمية لمحة الطبية. أجب بالعربية بدقة ووضوح." },
  ];
  for (const h of history) {
    messages.push({ role: h.role ?? "user", content: String(h.content ?? "") });
  }
  messages.push({ role: "user", content: userMessage });

  let reply = "";
  let tokens = 0;
  try {
    const r = await fetch("https://api.x.ai/v1/chat/completions", {
      method: "POST",
      headers: { "Content-Type": "application/json", "Authorization": "Bearer " + settings.ai_api_key },
      body: JSON.stringify({
        model: settings.ai_model ?? "grok-2-1212",
        messages,
        temperature: 0.5,
        max_tokens: 1024,
      }),
    });
    if (!r.ok) {
      const t = await r.text();
      return json({ error: "upstream", detail: t.slice(0, 300) }, 502);
    }
    const d = await r.json();
    if (d.choices?.[0]) reply = d.choices[0].message?.content ?? "";
    tokens = d.usage?.total_tokens ?? 0;
  } catch (e: unknown) {
    return json({ error: "upstream", detail: e instanceof Error ? e.message : String(e) }, 502);
  }

  await admin.from("ai_daily_usage").upsert({
    user_id: userId,
    usage_date: today,
    messages_used: used + 1,
    total_tokens: tokens,
  }, { onConflict: "user_id,usage_date" });

  try {
    await admin.from("ai_usage_log").insert({
      user_id: userId,
      user_message: userMessage.slice(0, 2000),
      assistant_reply: reply.slice(0, 4000),
      tokens_used: tokens,
    });
  } catch { /* ignore */ }

  return json({ reply });
});
