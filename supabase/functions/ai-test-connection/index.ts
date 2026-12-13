// ai-test-connection v3 - model auto-healing
// v3 changes (vs v2):
//   1. Gemini model list refreshed: Google retired "gemini-2.5-flash" and
//      "gemini-2.0-flash" for new projects ("no longer available"), which made
//      every VALID Gemini key — including the new "AQ." key format — fail with
//      the misleading "المفتاح غير صالح". Now current models are tried, and
//      when Google answers "no longer available ... use models/X", X is parsed
//      from the error and retried automatically.
//   2. Gemini auth uses the x-goog-api-key header (works with legacy AIza keys
//      and the new AQ. keys alike).
//   3. CORS preflight echoes the browser's requested headers. Flutter web
//      sends x-client-info, which was missing from the allow-list and broke
//      the admin panel in browsers ("ClientException: Failed to fetch").
//   The v2 ADMIN-ONLY gate is unchanged (requires an authenticated active
//   admin/superadmin JWT).
import { serve } from "https://deno.land/std@0.177.0/http/server.ts";

function corsHeaders(req: Request): Record<string, string> {
  const asked = (req.headers.get("access-control-request-headers") ?? "").trim();
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": asked.length > 0
      ? asked
      : "Content-Type, Authorization, apikey, x-client-info",
  };
}

function respond(req: Request, obj: any, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { ...corsHeaders(req), "Content-Type": "application/json" },
  });
}

function decodeJwt(t: string): any | null {
  try {
    const p = t.replace(/^Bearer\s+/i, "").split(".");
    if (p.length < 2) return null;
    return JSON.parse(atob(p[1].replace(/-/g, "+").replace(/_/g, "/")));
  } catch {
    return null;
  }
}

// Test one OpenAI-compatible model
async function tryOA(base: string, key: string, model: string, extra: Record<string,string> = {}, timeoutMs = 5000): Promise<boolean> {
  const c = new AbortController();
  const t = setTimeout(() => c.abort(), timeoutMs);
  try {
    const r = await fetch(base + "/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer " + key,
        ...extra,
      },
      body: JSON.stringify({
        model,
        messages: [{ role: "user", content: "Hi" }],
        max_tokens: 1,
      }),
      signal: c.signal,
    });
    clearTimeout(t);
    if (r.ok) return true;
    let body = "";
    try { body = await r.text(); } catch {}
    const low = body.toLowerCase();
    // Auth failure = wrong key for this provider
    if (r.status === 401 || r.status === 403) return false;
    if (low.includes("api key") && !low.includes("model")) return false;
    if (low.includes("unauthorized") || low.includes("incorrect api key") || low.includes("invalid api key")) {
      if (!low.includes("model")) return false;
    }
    // 400/404/429 with no auth error = key works, model issue
    if (r.status === 400 || r.status === 404 || r.status === 429) return true;
    return false;
  } catch {
    clearTimeout(t);
    return false;
  }
}

type GemResult = { ok: boolean; model: string | null; retired: boolean };

// Try one Gemini model. On Google's "model no longer available" 404 the
// recommended replacement is parsed from the error and retried once, so a
// valid key keeps working across Google's model retirements.
async function tryGem(key: string, model: string, timeoutMs = 6000): Promise<GemResult> {
  const attempt = async (m: string): Promise<{ status: number; body: string } | null> => {
    const c = new AbortController();
    const t = setTimeout(() => c.abort(), timeoutMs);
    try {
      const r = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${m}:generateContent`,
        {
          method: "POST",
          headers: { "Content-Type": "application/json", "x-goog-api-key": key },
          body: JSON.stringify({
            contents: [{ role: "user", parts: [{ text: "Hi" }] }],
            generationConfig: { maxOutputTokens: 1 },
          }),
          signal: c.signal,
        }
      );
      clearTimeout(t);
      let body = "";
      try { body = await r.text(); } catch {}
      return { status: r.status, body };
    } catch {
      clearTimeout(t);
      return null;
    }
  };

  const first = await attempt(model);
  if (!first) return { ok: false, model: null, retired: false };
  if (first.status >= 200 && first.status < 300) return { ok: true, model, retired: false };
  const low = first.body.toLowerCase();
  // Auth problems = the key itself is bad
  if (first.status === 401 || first.status === 403) return { ok: false, model: null, retired: false };
  if (low.includes("api_key_invalid")) return { ok: false, model: null, retired: false };
  if (low.includes("api key") && (low.includes("not valid") || low.includes("invalid"))) {
    return { ok: false, model: null, retired: false };
  }
  // Model retired: Google recommends a replacement — parse it and retry.
  if (first.status === 404 && low.includes("no longer available")) {
    const m = first.body.match(/models\/([A-Za-z0-9._\-]+)/);
    const rec = m ? m[1] : "";
    if (rec && rec !== model) {
      const second = await attempt(rec);
      if (second && second.status >= 200 && second.status < 300) {
        return { ok: true, model: rec, retired: false };
      }
    }
    // Key authenticated fine, but every candidate model is gone.
    return { ok: false, model: null, retired: true };
  }
  return { ok: false, model: null, retired: false };
}

type Provider = {
  id: string;
  name: string;
  base: string;
  models: string[];
  isGemini?: boolean;
  headers?: Record<string, string>;
};

const PROVIDERS: Provider[] = [
  {
    id: "orcarouter",
    name: "OrcaRouter",
    base: "https://api.orcarouter.ai/v1",
    models: ["orcarouter/free", "deepseek/deepseek-v4-flash-free", "deepseek/deepseek-v4.1-flash-free"],
  },
  {
    id: "openrouter",
    name: "OpenRouter",
    base: "https://openrouter.ai/api/v1",
    models: ["deepseek/deepseek-chat-v3-0324:free", "meta-llama/llama-3.3-70b-instruct:free"],
    headers: { "HTTP-Referer": "https://lamhah.academy", "X-Title": "Lamhah Academy" },
  },
  {
    id: "groq",
    name: "Groq",
    base: "https://api.groq.com/openai/v1",
    models: ["llama-3.3-70b-versatile", "llama-3.1-8b-instant"],
  },
  {
    id: "gemini",
    name: "Google Gemini",
    base: "https://generativelanguage.googleapis.com/v1beta",
    // gemini-flash-latest is a living alias that tracks Google's current
    // flash model, so this list survives future retirements; the two pinned
    // models are fallbacks (and tryGem also retries with whatever model
    // Google recommends in its error).
    models: ["gemini-flash-latest", "gemini-3.8-flash", "gemini-3.5-flash-lite"],
    isGemini: true,
  },
  {
    id: "xai",
    name: "xAI Grok",
    base: "https://api.x.ai/v1",
    models: ["grok-2-1212"],
  },
];

// Pick providers to test based on key prefix
function pickProviders(key: string): Provider[] {
  if (key.startsWith("sk-orca-")) {
    return [PROVIDERS[0]]; // OrcaRouter only
  }
  if (key.startsWith("sk-or-v1-") || key.startsWith("sk-or-v0-")) {
    return [PROVIDERS[1]]; // OpenRouter
  }
  if (key.startsWith("gsk_")) {
    return [PROVIDERS[2]]; // Groq
  }
  if (key.startsWith("AIza") || key.startsWith("AQ.")) {
    return [PROVIDERS[3]]; // Gemini
  }
  if (key.startsWith("xai-") || key.startsWith("xpl_") || key.startsWith("grok_")) {
    return [PROVIDERS[4]]; // xAI
  }
  if (key.startsWith("sk-")) {
    // Generic sk-: try OpenRouter, OrcaRouter, Groq (the free ones most likely)
    return [PROVIDERS[1], PROVIDERS[0], PROVIDERS[2]];
  }
  return [PROVIDERS[3], PROVIDERS[1], PROVIDERS[0]]; // Gemini, OpenRouter, OrcaRouter
}

serve(async (req) => {
  // CORS preflight — echo the requested headers so Flutter web clients
  // (which send x-client-info) pass the preflight.
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders(req) });
  }

  // ---- v2 ADMIN GATE (unchanged) --------------------------------------
  const surl = Deno.env.get("SUPABASE_URL") ?? "";
  const skey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!surl || !skey) return respond(req, { success: false, error: "server_not_configured", v: 3 }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const jwt = decodeJwt(authHeader);
  const uid = jwt?.sub ?? "";
  if (!uid) return respond(req, { success: false, error: "auth_required", v: 3 }, 401);

  try {
    const r = await fetch(`${surl}/rest/v1/profiles?id=eq.${uid}&select=role,account_status`, {
      headers: { apikey: skey, Authorization: "Bearer " + skey },
    });
    if (!r.ok) return respond(req, { success: false, error: "auth_check_failed", v: 3 }, 403);
    const rows = await r.json();
    const prof = Array.isArray(rows) ? rows[0] : null;
    const role = String(prof?.role ?? "");
    const status = String(prof?.account_status ?? "");
    if (!["admin", "superadmin"].includes(role) || status !== "active") {
      return respond(req, { success: false, error: "forbidden_admin_only", v: 3 }, 403);
    }
  } catch {
    return respond(req, { success: false, error: "auth_check_failed", v: 3 }, 403);
  }
  // ---------------------------------------------------------------------

  try {
    const body = await req.json().catch(() => ({}));
    const key = String(body.apiKey || body.api_key || "").trim();

    if (!key || key.length < 8) {
      return respond(req, { success: false, error: "مفتاح غير صالح" }, 400);
    }

    const candidates = pickProviders(key);
    let sawRetired = false;

    for (const prov of candidates) {
      if (prov.isGemini) {
        for (const model of prov.models) {
          const got = await tryGem(key, model);
          if (got.ok && got.model) {
            return respond(req, {
              success: true,
              provider: prov.id,
              providerName: prov.name,
              baseUrl: "https://generativelanguage.googleapis.com/v1beta",
              model: got.model,
              format: "gemini",
              message: "تم الاتصال بنجاح مع " + prov.name,
            });
          }
          if (got.retired) sawRetired = true;
        }
      } else {
        for (const model of prov.models) {
          const ok = await tryOA(prov.base, key, model, prov.headers || {});
          if (ok) {
            return respond(req, {
              success: true,
              provider: prov.id,
              providerName: prov.name,
              baseUrl: prov.base,
              model,
              format: "openai",
              message: "تم الاتصال بنجاح مع " + prov.name,
            });
          }
        }
      }
    }

    return respond(req, {
      success: false,
      error: sawRetired
        ? "المفتاح صالح لكن نماذج Gemini المعدّة لم تعد متاحة. حدّث التطبيق لأحدث إصدار."
        : "المفتاح غير صالح. تأكد من نسخه كاملاً من صفحة المزود.",
      testedProvider: candidates[0]?.name || "",
      v: 3,
    });
  } catch (e: any) {
    return respond(
      req,
      { success: false, error: e?.message ? String(e.message) : "خطأ داخلي", v: 3 },
      500
    );
  }
});
