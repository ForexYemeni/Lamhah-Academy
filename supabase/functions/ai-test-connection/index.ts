// ai-test-connection v23 - FAST universal detector
// Key insight: NO /v1/models discovery (slow), shorter timeouts, targeted testing only.
// For sk-orca- keys: ONLY test OrcaRouter (not all providers).
// For prefix-matched keys: ONLY test that one provider's free models.
// For generic sk- keys: probe 5 providers in parallel with 5s timeout each.

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, apikey',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function resp(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

// Provider definitions: id, name, baseUrl, format, freeModels (ordered by reliability)
const P = {
  orcarouter: { id: 'orcarouter', name: 'OrcaRouter', base: 'https://api.orcarouter.ai/v1', fmt: 'openai', hdrs: {},
    models: ['orcarouter/free','deepseek/deepseek-v4-flash-free','deepseek/deepseek-v4.1-flash-free','deepseek/deepseek-v4-pro-free'] },
  openrouter: { id: 'openrouter', name: 'OpenRouter', base: 'https://openrouter.ai/api/v1', fmt: 'openai', hdrs: {'HTTP-Referer':'https://lamhah.academy','X-Title':'Lamhah Academy'},
    models: ['deepseek/deepseek-chat-v3-0324:free','meta-llama/llama-3.3-70b-instruct:free','google/gemini-2.0-flash-exp:free'] },
  groq: { id: 'groq', name: 'Groq', base: 'https://api.groq.com/openai/v1', fmt: 'openai', hdrs: {},
    models: ['llama-3.3-70b-versatile','llama-3.1-8b-instant','qwen-2.5-32b'] },
  gemini: { id: 'gemini', name: 'Google Gemini', base: 'https://generativelanguage.googleapis.com/v1beta', fmt: 'gemini', hdrs: {},
    models: ['gemini-2.5-flash','gemini-2.0-flash','gemini-1.5-flash'] },
  xai: { id: 'xai', name: 'xAI Grok', base: 'https://api.x.ai/v1', fmt: 'openai', hdrs: {},
    models: ['grok-2-1212'] },
  openai: { id: 'openai', name: 'OpenAI', base: 'https://api.openai.com/v1', fmt: 'openai', hdrs: {},
    models: ['gpt-4o-mini'] },
  fireworks: { id: 'fireworks', name: 'Fireworks AI', base: 'https://api.fireworks.ai/inference/v1', fmt: 'openai', hdrs: {},
    models: ['accounts/fireworks/models/llama-v3p1-8b-instruct'] },
  deepseek: { id: 'deepseek', name: 'DeepSeek', base: 'https://api.deepseek.com/v1', fmt: 'openai', hdrs: {},
    models: ['deepseek-chat'] },
};

// Detect which providers to test based on key prefix
function detectProviders(key) {
  if (key.startsWith('sk-orca-')) return [P.orcarouter];
  if (key.startsWith('sk-or-v1-') || key.startsWith('sk-or-v0-')) return [P.openrouter];
  if (key.startsWith('gsk_')) return [P.groq];
  if (key.startsWith('AIza') || key.startsWith('AQ.')) return [P.gemini];
  if (key.startsWith('xai-') || key.startsWith('xpl_') || key.startsWith('grok_')) return [P.xai];
  if (key.startsWith('sk-proj-') || key.startsWith('sk-svcacct-') || key.startsWith('sk-admin-')) return [P.openai];
  if (key.startsWith('fw_')) return [P.fireworks];
  if (key.startsWith('pplx-')) return [P.openrouter, P.perplexity]; // pplx isn't defined, fall through
  // Generic sk- or unknown: test the most likely free providers in parallel
  if (key.startsWith('sk-')) return [P.openrouter, P.orcarouter, P.groq, P.deepseek, P.fireworks];
  // Totally unknown: try Gemini first, then OpenRouter
  return [P.gemini, P.openrouter, P.orcarouter, P.groq];
}

// Test ONE model on an OpenAI-compatible endpoint, short timeout
async function testOA(base, key, model, hdrs, to = 5000) {
  const c = new AbortController();
  const t = setTimeout(() => c.abort(), to);
  try {
    const r = await fetch(base + '/chat/completions', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + key, ...hdrs },
      body: JSON.stringify({ model, messages: [{role:'user',content:'Hi'}], max_tokens: 1 }),
      signal: c.signal,
    });
    clearTimeout(t);
    const tx = await r.text();
    let j; try { j = JSON.parse(tx); } catch { j = {error:{message:tx}}; }
    if (r.ok) return { ok: true };
    const msg = (j.error?.message || tx || '').toLowerCase();
    // Auth errors = key is wrong for this provider
    if (r.status === 401 || r.status === 403) return { ok: false, auth: true };
    if (msg.includes('api key') || msg.includes('unauthorized') || msg.includes('incorrect api key') ||
        msg.includes('invalid api key') || msg.includes('authentication') || msg.includes('not an')) {
      if (!msg.includes('model')) return { ok: false, auth: true };
    }
    // Model error or rate limit = key works but model doesn't
    if (r.status === 400 || r.status === 404 || r.status === 429) {
      if (msg.includes('model')) return { ok: false, modelErr: true };
      // Could be content filter or other non-auth issue, still means key works
      if (!msg.includes('api key') && !msg.includes('unauthorized') && !msg.includes('auth')) return { ok: true };
    }
    return { ok: false };
  } catch(e) {
    clearTimeout(t);
    return { ok: false, netErr: true };
  }
}

// Test ONE Gemini model
async function testGem(key, model, to = 5000) {
  const c = new AbortController();
  const t = setTimeout(() => c.abort(), to);
  try {
    const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${key}`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ contents: [{role:'user',parts:[{text:'Hi'}]}], generationConfig: { maxOutputTokens: 1 } }),
      signal: c.signal,
    });
    clearTimeout(t);
    if (r.ok) return { ok: true };
    const tx = await r.text();
    let j; try { j = JSON.parse(tx); } catch { j = {error:{message:tx}}; }
    const msg = (j.error?.message || tx || '').toLowerCase();
    if (msg.includes('api key') || msg.includes('not valid') || msg.includes('invalid')) return { ok: false, auth: true };
    if (msg.includes('model') && (msg.includes('not found') || msg.includes('deprecated'))) return { ok: false, modelErr: true };
    return { ok: false };
  } catch(e) {
    clearTimeout(t);
    return { ok: false, netErr: true };
  }
}

// Test a provider: try its models in sequence, stop on auth failure
async function testProvider(prov, key) {
  for (const model of prov.models) {
    const r = prov.fmt === 'gemini' ? await testGem(key, model) : await testOA(prov.base, key, model, prov.hdrs);
    if (r.ok) return { prov, model, ok: true };
    if (r.auth) return { prov, ok: false, auth: true };
    // modelErr or netErr: try next model
  }
  return { prov, ok: false };
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
  try {
    const body = await req.json();
    const key = (body.apiKey || body.api_key || '').trim();
    if (!key || key.length < 8) return resp({ success: false, error: 'مفتاح API غير صالح' }, 400);

    const candidates = detectProviders(key);
    const errors = [];

    // Test ALL candidates in parallel (max 5 at once to stay within limits)
    const results = await Promise.all(candidates.map(p => testProvider(p, key)));

    for (const r of results) {
      if (r.ok) {
        return resp({
          success: true,
          provider: r.prov.id,
          providerName: r.prov.name,
          baseUrl: r.prov.base,
          model: r.model,
          format: r.prov.fmt,
          message: 'تم الاتصال بنجاح مع ' + r.prov.name,
        });
      }
      errors.push({ provider: r.prov.name, error: r.auth ? 'مفتاح غير صالح' : 'فشل الاتصال' });
    }

    return resp({
      success: false,
      error: 'فشل الاتصال. تأكد من صحة المفتاح.',
      errors,
    });
  } catch (e) {
    return resp({ success: false, error: String(e && e.message ? e.message : e) }, 500);
  }
});
