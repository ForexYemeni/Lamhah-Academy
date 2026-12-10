// ai-test-connection v18 — Try Gemini first for unknown keys, xAI for grok keys.
const corsHeaders = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
function json(body, status) { if (status === undefined) status = 200; return new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } }); }
async function verifyAdmin(req) {
  const authHeader = req.headers.get("Authorization") || ""; const supabaseUrl = Deno.env.get("SUPABASE_URL") || ""; const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || "";
  if (!authHeader.startsWith("Bearer ")) return { ok: false, message: "يجب تسجيل الدخول" };
  try {
    const meResp = await fetch(supabaseUrl + "/auth/v1/user", { headers: { Authorization: authHeader, apikey: anonKey } });
    if (!meResp.ok) return { ok: false, message: "جلسة غير صالحة" };
    const me = await meResp.json();
    const profResp = await fetch(supabaseUrl + "/rest/v1/profiles?id=eq." + encodeURIComponent(me.id) + "&select=role", { headers: { Authorization: authHeader, apikey: anonKey } });
    if (!profResp.ok) return { ok: false, message: "تعذر التحقق من الصلاحيات" };
    const profArr = await profResp.json(); const role = (profArr && profArr[0] && profArr[0].role) || "";
    if (role !== "admin" && role !== "superadmin") return { ok: false, message: "للمديرين فقط" };
    return { ok: true };
  } catch (e) { return { ok: false, message: "auth_error: " + (e.message || String(e)) }; }
}
async function testGemini(apiKey) {
  const models = ["gemini-2.0-flash", "gemini-1.5-flash"]; const errors = [];
  for (const model of models) {
    try {
      const url = "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent?key=" + encodeURIComponent(apiKey);
      const resp = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ contents: [{ parts: [{ text: "hi" }] }], generationConfig: { maxOutputTokens: 5, temperature: 0 } }) });
      const text = await resp.text();
      if (!resp.ok) {
        let detail = text.slice(0, 300);
        try { const err = JSON.parse(text); if (err?.error?.message) detail = String(err.error.message); else if (err?.error?.status) detail = String(err.error.status) + ": " + String(err.error.message || ""); } catch (ignored) {}
        const lc = detail.toLowerCase();
        if (lc.indexOf("api key not valid") !== -1 || lc.indexOf("api key not found") !== -1 || lc.indexOf("forbidden") !== -1 || lc.indexOf("permission denied") !== -1 || lc.indexOf("unauthorized") !== -1) return { ok: false, message: "Google Gemini: " + detail, provider: "gemini" };
        if (lc.indexOf("not found") !== -1 || lc.indexOf("model") !== -1) { errors.push(model + ": " + detail); continue; }
        errors.push(model + " (" + resp.status + "): " + detail); continue;
      }
      return { ok: true, model: model, provider: "gemini" };
    } catch (e) { errors.push(model + ": " + (e.message || String(e))); }
  }
  return { ok: false, message: "Gemini: " + errors.join(" | "), provider: "gemini" };
}
async function testXAI(apiKey) {
  const models = ["grok-2-1212", "grok-3-mini"]; const errors = [];
  for (const model of models) {
    try {
      const resp = await fetch("https://api.x.ai/v1/chat/completions", { method: "POST", headers: { "Content-Type": "application/json", Authorization: "Bearer " + apiKey }, body: JSON.stringify({ model: model, messages: [{ role: "user", content: "hi" }], max_tokens: 5, temperature: 0 }) });
      const text = await resp.text();
      if (!resp.ok) {
        let detail = text.slice(0, 300);
        try { const err = JSON.parse(text); if (err?.error) detail = typeof err.error === "string" ? err.error : (err.error?.message || JSON.stringify(err.error)); } catch (ignored) {}
        return { ok: false, message: "xAI (" + resp.status + "): " + detail, provider: "xai" };
      }
      let respModel = model; try { const d = JSON.parse(text); if (d?.model) respModel = String(d.model); } catch (ignored) {}
      return { ok: true, model: respModel, provider: "xai" };
    } catch (e) { errors.push("xAI " + model + ": " + (e.message || String(e))); }
  }
  return { ok: false, message: "xAI: " + errors.join(" | "), provider: "xai" };
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ ok: false, message: "method_not_allowed" }, 405);
  const auth = await verifyAdmin(req); if (!auth.ok) return json({ ok: false, message: auth.message }, 403);
  let apiKey = ""; try { const body = await req.json(); apiKey = String((body && body.api_key) || "").trim(); } catch (ignored) {}
  if (!apiKey) return json({ ok: false, message: "المفتاح فارغ. احصل على مفتاح مجاني من aistudio.google.com/apikey" });
  const looksLikeXAI = apiKey.indexOf("xai-") === 0 || apiKey.indexOf("xpl_") === 0 || apiKey.indexOf("grok_") === 0;
  const first = looksLikeXAI ? await testXAI(apiKey) : await testGemini(apiKey);
  if (first.ok) return json(first);
  const second = looksLikeXAI ? await testGemini(apiKey) : await testXAI(apiKey);
  if (second.ok) return json(second);
  return json({ ok: false, message: "فشل المزودين:\n① " + first.message + "\n② " + second.message });
});
