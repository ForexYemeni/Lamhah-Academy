// ai-test-connection v2 - security hardening
// v2 changes: ADMIN-ONLY gate. The function now requires a valid authenticated
// JWT belonging to an active admin/superadmin profile. Previously anyone with
// the public anon key could use this endpoint as a free "API key validator".
import { serve } from "https://deno.land/std@0.177.0/http/server.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "Content-Type, Authorization, apikey",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function respond(obj: any, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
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

// Test one Gemini model
async function tryGem(key: string, model: string, timeoutMs = 5000): Promise<boolean> {
  const c = new AbortController();
  const t = setTimeout(() => c.abort(), timeoutMs);
  try {
    const r = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(key)}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ role: "user", parts: [{ text: "Hi" }] }],
          generationConfig: { maxOutputTokens: 1 },
        }),
        signal: c.signal,
      }
    );
    clearTimeout(t);
    if (r.ok) return true;
    let body = "";
    try { body = await r.text(); } catch {}
    const low = body.toLowerCase();
    if (low.includes("api key") || low.includes("not valid") || low.includes("invalid")) return false;
    return false;
  } catch {
    clearTimeout(t);
    return false;
  }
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
    models: ["gemini-2.5-flash", "gemini-2.0-flash"],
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
  // CORS preflight
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS });
  }

  // ---- v2 ADMIN GATE -------------------------------------------------
  const surl = Deno.env.get("SUPABASE_URL") ?? "";
  const skey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!surl || !skey) return respond({ success: false, error: "server_not_configured", v: 2 }, 500);

  const authHeader = req.headers.get("Authorization") ?? "";
  const jwt = decodeJwt(authHeader);
  const uid = jwt?.sub ?? "";
  if (!uid) return respond({ success: false, error: "auth_required", v: 2 }, 401);

  try {
    const r = await fetch(`${surl}/rest/v1/profiles?id=eq.${uid}&select=role,account_status`, {
      headers: { apikey: skey, Authorization: "Bearer " + skey },
    });
    if (!r.ok) return respond({ success: false, error: "auth_check_failed", v: 2 }, 403);
    const rows = await r.json();
    const prof = Array.isArray(rows) ? rows[0] : null;
    const role = String(prof?.role ?? "");
    const status = String(prof?.account_status ?? "");
    if (!["admin", "superadmin"].includes(role) || status !== "active") {
      return respond({ success: false, error: "forbidden_admin_only", v: 2 }, 403);
    }
  } catch {
    return respond({ success: false, error: "auth_check_failed", v: 2 }, 403);
  }
  // ---------------------------------------------------------------------

  try {
    const body = await req.json().catch(() => ({}));
    const key = String(body.apiKey || body.api_key || "").trim();

    if (!key || key.length < 8) {
      return respond({ success: false, error: "مفتاح غير صالح" }, 400);
    }

    const candidates = pickProviders(key);

    for (const prov of candidates) {
      for (const model of prov.models) {
        const ok = prov.isGemini
          ? await tryGem(key, model)
          : await tryOA(prov.base, key, model, prov.headers || {});
        if (ok) {
          return respond({
            success: true,
            provider: prov.id,
            providerName: prov.name,
            baseUrl: prov.isGemini ? "https://generativelanguage.googleapis.com/v1beta" : prov.base,
            model,
            format: prov.isGemini ? "gemini" : "openai",
            message: "تم الاتصال بنجاح مع " + prov.name,
          });
        }
      }
    }

    return respond({
      success: false,
      error: "المفتاح غير صالح. تأكد من نسخه كاملاً من صفحة المزود.",
      testedProvider: candidates[0]?.name || "",
    });
  } catch (e: any) {
    return respond(
      { success: false, error: e?.message ? String(e.message) : "خطأ داخلي" },
      500
    );
  }
});
