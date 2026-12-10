// ai-test-connection v16 — ZERO imports. Lenient key validation (no prefix check — let xAI decide).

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

async function verifyAdmin(req) {
  const authHeader = req.headers.get("Authorization") ?? "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!authHeader.startsWith("Bearer ")) return { ok: false, message: "يجب تسجيل الدخول" };
  try {
    const meResp = await fetch(supabaseUrl + "/auth/v1/user", {
      headers: { Authorization: authHeader, apikey: anonKey },
    });
    if (!meResp.ok) return { ok: false, message: "جلسة غير صالحة" };
    const me = await meResp.json();
    const profResp = await fetch(
      supabaseUrl + "/rest/v1/profiles?id=eq." + encodeURIComponent(me.id) + "&select=role",
      { headers: { Authorization: authHeader, apikey: anonKey } },
    );
    if (!profResp.ok) return { ok: false, message: "تعذر التحقق من الصلاحيات" };
    const profArr = await profResp.json();
    const role = (profArr && profArr[0] && profArr[0].role) || "";
    if (role !== "admin" && role !== "superadmin") return { ok: false, message: "للمديرين فقط" };
    return { ok: true };
  } catch (e) {
    return { ok: false, message: "auth_error: " + (e.message || String(e)) };
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ ok: false, message: "method_not_allowed" }, 405);

  const auth = await verifyAdmin(req);
  if (!auth.ok) return json({ ok: false, message: auth.message }, 403);

  let apiKey = "";
  try {
    const body = await req.json();
    apiKey = String(body?.api_key ?? "").trim();
  } catch {}

  if (!apiKey) return json({ ok: false, message: "المفتاح فارغ. الصق المفتاح من console.x.ai" });

  const modelsToTry = ["grok-2-1212", "grok-3", "grok-3-mini"];
  let lastErr = "";
  for (const model of modelsToTry) {
    try {
      const resp = await fetch("https://api.x.ai/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + apiKey,
        },
        body: JSON.stringify({
          model,
          messages: [{ role: "user", content: "ping" }],
          max_tokens: 5,
          temperature: 0,
        }),
      });
      const text = await resp.text();
      if (!resp.ok) {
        let detail = text.slice(0, 500);
        try {
          const err = JSON.parse(text);
          if (err?.error) detail = typeof err.error === "string" ? err.error : JSON.stringify(err.error);
          if (err?.message) detail = String(err.message);
        } catch {}
        // Model not found → try next
        const lc = detail.toLowerCase();
        if (lc.includes("model") && (lc.includes("not found") || lc.includes("exist") || lc.includes("invalid"))) {
          lastErr = "xAI " + resp.status + ": " + detail;
          continue;
        }
        return json({ ok: false, message: "xAI " + resp.status + ": " + detail });
      }
      let respModel = model;
      try {
        const d = JSON.parse(text);
        if (d?.model) respModel = String(d.model);
      } catch {}
      return json({ ok: true, model: respModel, provider: "xai" });
    } catch (e) {
      lastErr = "فشل الاتصال بـ xAI: " + (e?.message || String(e));
    }
  }

  return json({ ok: false, message: lastErr });
});
