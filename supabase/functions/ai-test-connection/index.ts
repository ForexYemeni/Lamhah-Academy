// ai-test-connection v17 — ZERO imports. Multi-provider (Gemini free + xAI paid). Auto-detect.
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function json(body, status) {
  if (status === undefined) status = 200;
  return new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
}
async function verifyAdmin(req) {
  const authHeader = req.headers.get("Authorization") || "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || "";
  if (!authHeader.startsWith("Bearer ")) return { ok: false, message: "يجب تسجيل الدخول" };
  try {
    const meResp = await fetch(supabaseUrl + "/auth/v1/user", { headers: { Authorization: authHeader, apikey: anonKey } });
    if (!meResp.ok) return { ok: false, message: "جلسة غير صالحة" };
    const me = await meResp.json();
    const profResp = await fetch(supabaseUrl + "/rest/v1/profiles?id=eq." + encodeURIComponent(me.id) + "&select=role", { headers: { Authorization: authHeader, apikey: anonKey } });
    if (!profResp.ok) return { ok: false, message: "تعذر التحقق من الصلاحيات" };
    const profArr = await profResp.json();
    const role = (profArr && profArr[0] && profArr[0].role) || "";
    if (role !== "admin" && role !== "superadmin") return { ok: false, message: "للمديرين فقط" };
    return { ok: true };
  } catch (e) { return { ok: false, message: "auth_error: " + (e.message || String(e)) }; }
}
async function testGemini(apiKey) {
  const models = ["gemini-2.0-flash", "gemini-1.5-flash"];
  let lastErr = "";
  for (const model of models) {
    try {
      const url = "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent?key=" + encodeURIComponent(apiKey);
      const resp = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ contents: [{ parts: [{ text: "ping" }] }], generationConfig: { maxOutputTokens: 5, temperature: 0 } }) });
      const text = await resp.text();
      if (!resp.ok) {
        let detail = text.slice(0, 400);
        try { const err = JSON.parse(text); if (err?.error?.message) detail = String(err.error.message); } catch {}
        if (detail.toLowerCase().includes("model") && (detail.toLowerCase().includes("not found") || detail.toLowerCase().includes("exist"))) { lastErr = "Gemini " + resp.status + ": " + detail; continue; }
        return { ok: false, message: "Gemini " + resp.status + ": " + detail };
      }
      return { ok: true, model, provider: "gemini" };
    } catch (e) { lastErr = "فشل الاتصال بـ Gemini: " + (e.message || String(e)); }
  }
  return { ok: false, message: lastErr };
}
async function testXAI(apiKey) {
  const models = ["grok-2-1212", "grok-3-mini", "grok-3"];
  let lastErr = "";
  for (const model of models) {
    try {
      const resp = await fetch("https://api.x.ai/v1/chat/completions", { method: "POST", headers: { "Content-Type": "application/json", Authorization: "Bearer " + apiKey }, body: JSON.stringify({ model, messages: [{ role: "user", content: "ping" }], max_tokens: 5, temperature: 0 }) });
      const text = await resp.text();
      if (!resp.ok) {
        let detail = text.slice(0, 500);
        try { const err = JSON.parse(text); if (err?.error) detail = typeof err.error === "string" ? err.error : JSON.stringify(err.error); if (err?.message) detail = String(err.message); } catch {}
        const lc = detail.toLowerCase();
        if (lc.includes("model") && (lc.includes("not found") || lc.includes("exist") || lc.includes("invalid"))) { lastErr = "xAI " + resp.status + ": " + detail; continue; }
        return { ok: false, message: "xAI " + resp.status + ": " + detail };
      }
      let respModel = model;
      try { const d = JSON.parse(text); if (d?.model) respModel = String(d.model); } catch {}
      return { ok: true, model: respModel, provider: "xai" };
    } catch (e) { lastErr = "فشل الاتصال بـ xAI: " + (e.message || String(e)); }
  }
  return { ok: false, message: lastErr };
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ ok: false, message: "method_not_allowed" }, 405);
  const auth = await verifyAdmin(req);
  if (!auth.ok) return json({ ok: false, message: auth.message }, 403);
  let apiKey = "", forcedProvider = "";
  try { const body = await req.json(); apiKey = String(body?.api_key ?? "").trim(); forcedProvider = String(body?.provider ?? "").toLowerCase(); } catch {}
  if (!apiKey) return json({ ok: false, message: "المفتاح فارغ. احصل على مفتاح مجاني من aistudio.google.com/apikey (يبدأ بـ AIza)" });
  let provider = forcedProvider;
  if (!provider) {
    if (apiKey.startsWith("AIza")) provider = "gemini";
    else if (apiKey.startsWith("xai-") || apiKey.startsWith("xpl_") || apiKey.startsWith("grok_")) provider = "xai";
  }
  let result;
  if (provider === "gemini") result = await testGemini(apiKey);
  else if (provider === "xai") result = await testXAI(apiKey);
  else { result = await testGemini(apiKey); if (!result.ok) result = await testXAI(apiKey); }
  return json(result);
});
