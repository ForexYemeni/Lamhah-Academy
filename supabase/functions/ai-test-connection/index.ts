// ai-test-connection v15 — ZERO imports (native Deno only).
// Only tests the key against xAI; does NOT touch the DB.
// Saving is done in Dart client using admin session.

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
  const token = authHeader.slice(7);
  try {
    // Verify JWT and check admin role via PostgREST RPC (requires SECURITY DEFINER function is_admin_jwt)
    // Simpler: call our own get-profile endpoint using the user's JWT
    const meResp = await fetch(supabaseUrl + "/auth/v1/user", {
      headers: { Authorization: authHeader, apikey: anonKey },
    });
    if (!meResp.ok) return { ok: false, message: "جلسة غير صالحة" };
    const me = await meResp.json();
    const userId = me.id;
    // Check role via profiles table (RLS allows self-read)
    const profResp = await fetch(
      supabaseUrl + "/rest/v1/profiles?id=eq." + encodeURIComponent(userId) + "&select=role",
      { headers: { Authorization: authHeader, apikey: anonKey } },
    );
    if (!profResp.ok) return { ok: false, message: "تعذر التحقق من الصلاحيات" };
    const profArr = await profResp.json();
    const role = (profArr && profArr[0] && profArr[0].role) || "";
    if (role !== "admin" && role !== "superadmin") {
      return { ok: false, message: "للمديرين فقط" };
    }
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
  } catch { /* no body */ }

  if (!apiKey) {
    return json({ ok: false, message: "المفتاح فارغ" });
  }

  // Accept both xai- (current) and xpl_ (legacy) xAI key prefixes
  if (!apiKey.startsWith("xai-") && !apiKey.startsWith("xpl_")) {
    return json({
      ok: false,
      message: "صيغة المفتاح غير صحيحة. مفاتيح xAI تبدأ بـ xai- (أو xpl_ للمفاتيح القديمة).",
    });
  }

  try {
    const resp = await fetch("https://api.x.ai/v1/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + apiKey,
      },
      body: JSON.stringify({
        model: "grok-2-1212",
        messages: [{ role: "user", content: "ping" }],
        max_tokens: 5,
        temperature: 0,
      }),
    });
    const text = await resp.text();
    if (!resp.ok) {
      // Parse xAI error JSON for a friendlier message
      let detail = text.slice(0, 400);
      try {
        const err = JSON.parse(text);
        if (err?.error) detail = String(err.error);
        if (err?.message) detail = String(err.message);
      } catch {}
      return json({ ok: false, message: "xAI " + resp.status + ": " + detail });
    }
    let model = "grok-2-1212";
    try {
      const d = JSON.parse(text);
      if (d?.model) model = String(d.model);
    } catch {}
    return json({ ok: true, model, provider: "xai" });
  } catch (e) {
    return json({
      ok: false,
      message: "فشل الاتصال بـ xAI: " + (e?.message || String(e)),
    });
  }
});
