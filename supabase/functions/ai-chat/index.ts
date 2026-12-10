// ai-chat v17 — ZERO imports. Multi-provider: Google Gemini (free) + xAI.
const corsHeaders = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
function json(body, status) { if (status === undefined) status = 200; return new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } }); }
async function rpc(supabaseUrl, anonKey, authHeader, name, params) {
  const r = await fetch(supabaseUrl + "/rest/v1/rpc/" + name, { method: "POST", headers: { "Content-Type": "application/json", Authorization: authHeader, apikey: anonKey }, body: params ? JSON.stringify(params) : "{}" });
  const text = await r.text(); let data = null; try { data = text ? JSON.parse(text) : null; } catch { data = text; } return { ok: r.ok, status: r.status, data };
}
async function callGemini(apiKey, model, messages) {
  const contents = []; let systemInstruction = null;
  for (const m of messages) { if (m.role === "system") { systemInstruction = { parts: [{ text: m.content }] }; continue; } contents.push({ role: m.role === "assistant" ? "model" : "user", parts: [{ text: m.content }] }); }
  const url = "https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent?key=" + encodeURIComponent(apiKey);
  const body = { contents, generationConfig: { maxOutputTokens: 1024, temperature: 0.5 } }; if (systemInstruction) body.systemInstruction = systemInstruction;
  const r = await fetch(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
  const text = await r.text();
  if (!r.ok) { let detail = text.slice(0, 500); try { const err = JSON.parse(text); if (err?.error?.message) detail = String(err.error.message); } catch {} return { error: "upstream: " + detail }; }
  try { const d = JSON.parse(text); return { reply: d?.candidates?.[0]?.content?.parts?.[0]?.text ?? "", tokens: d?.usageMetadata?.totalTokenCount ?? 0 }; } catch (e) { return { error: "parse_error: " + (e.message || String(e)) }; }
}
async function callXAI(apiKey, model, messages) {
  const r = await fetch("https://api.x.ai/v1/chat/completions", { method: "POST", headers: { "Content-Type": "application/json", Authorization: "Bearer " + apiKey }, body: JSON.stringify({ model, messages, temperature: 0.5, max_tokens: 1024 }) });
  const text = await r.text();
  if (!r.ok) { let detail = text.slice(0, 500); try { const err = JSON.parse(text); if (err?.error) detail = typeof err.error === "string" ? err.error : JSON.stringify(err.error); } catch {} return { error: "upstream: " + detail }; }
  try { const d = JSON.parse(text); return { reply: d?.choices?.[0]?.message?.content ?? "", tokens: d?.usage?.total_tokens ?? 0 }; } catch (e) { return { error: "parse_error: " + (e.message || String(e)) }; }
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  const supabaseUrl = Deno.env.get("SUPABASE_URL") || ""; const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || "";
  if (!supabaseUrl || !anonKey) return json({ error: "server_not_configured" }, 500);
  const authHeader = req.headers.get("Authorization") || ""; if (!authHeader.startsWith("Bearer ")) return json({ error: "auth_required" }, 401);
  const cfgRes = await rpc(supabaseUrl, anonKey, authHeader, "get_ai_config_for_request", null);
  if (!cfgRes.ok || !cfgRes.data) return json({ error: "ai_not_available" }, 503);
  const cfg = cfgRes.data; if (!cfg.enabled || !cfg.connected || !cfg.api_key) return json({ error: "ai_not_connected" }, 503);
  let body = {}; try { body = await req.json(); } catch {}
  const userMessage = String(body?.message ?? "").trim(); if (!userMessage) return json({ error: "empty_message" }, 400);
  const history = Array.isArray(body?.history) ? body.history.slice(-20) : [];
  const messages = [{ role: "system", content: "أنت مساعد طبي تعليمي لأكاديمية لمحة الطبية. أجب بالعربية بدقة ووضوح، وكن مفيداً وموجزاً." }];
  for (const h of history) messages.push({ role: h?.role ?? "user", content: String(h?.content ?? "") });
  messages.push({ role: "user", content: userMessage });
  const provider = String(cfg.provider ?? (cfg.api_key?.startsWith("AIza") ? "gemini" : "xai"));
  const model = String(cfg.model ?? (provider === "gemini" ? "gemini-2.0-flash" : "grok-2-1212"));
  const result = provider === "gemini" ? await callGemini(cfg.api_key, model, messages) : await callXAI(cfg.api_key, model, messages);
  if (result.error) return json({ error: result.error }, 502);
  try { await rpc(supabaseUrl, anonKey, authHeader, "record_ai_usage", { p_messages_used: 1, p_tokens: result.tokens || 0, p_user_msg: userMessage.slice(0, 2000), p_assistant_reply: (result.reply || "").slice(0, 4000) }); } catch {}
  return json({ reply: result.reply, model, provider });
});
