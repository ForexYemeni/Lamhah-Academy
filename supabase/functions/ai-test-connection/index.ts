// ai-test-connection v8 - same pattern as working library-access: Deno.serve + esm.sh/@supabase/supabase-js@2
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
  if (req.method !== "POST") return json({ ok: false, message: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceKey) return json({ ok: false, message: "server_not_configured" }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData?.user) return json({ ok: false, message: "يجب تسجيل الدخول" }, 401);
  const userId = userData.user.id;

  const { data: profile } = await userClient
    .from("profiles")
    .select("role")
    .eq("id", userId)
    .maybeSingle();
  const role = profile?.role ?? "";
  if (role !== "admin" && role !== "superadmin") {
    return json({ ok: false, message: "للمديرين فقط" }, 403);
  }

  let body: { api_key?: string } = {};
  try { body = await req.json(); } catch { /* ignore */ }

  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });

  let apiKey = (body.api_key ?? "").trim();
  if (apiKey) {
    await admin.from("platform_settings").update({
      ai_api_key: apiKey,
      ai_provider: "xai",
      ai_model: "grok-2-1212",
      updated_at: new Date().toISOString(),
    }).eq("id", 1);
  } else {
    const { data: s } = await admin
      .from("platform_settings")
      .select("ai_api_key")
      .eq("id", 1)
      .maybeSingle();
    apiKey = (s?.ai_api_key ?? "").toString().trim();
  }

  if (!apiKey) {
    await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
    return json({ ok: false, message: "لا يوجد مفتاح محفوظ. الصق مفتاح xAI." });
  }
  if (!apiKey.startsWith("xpl_")) {
    await admin.from("platform_settings").update({ ai_connected: false }).eq("id", 1);
    return json({ ok: false, message: "المفتاح يجب أن يبدأ بـ xpl_" });
  }

  let connected = false;
  let model = "grok-2-1212";
  let msg = "";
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
      const t = await resp.text();
      msg = "xAI error " + resp.status + ": " + t.slice(0, 300);
    } else {
      const d = await resp.json();
      if (d.model) model = d.model;
      connected = true;
    }
  } catch (e: unknown) {
    msg = "xAI connection failed: " + (e instanceof Error ? e.message : String(e));
  }

  await admin.from("platform_settings").update({
    ai_connected: connected,
    ai_model: model,
    updated_at: new Date().toISOString(),
  }).eq("id", 1);

  if (connected) return json({ ok: true, model, provider: "xai" });
  return json({ ok: false, message: msg });
});
