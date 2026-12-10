// ai-test-connection v24 - Simple, reliable, bulletproof
// Strategy: for prefixed keys, test ONLY that provider. Short timeouts. Wrap everything in try/catch.

function jsonResponse(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization, apikey',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Content-Type': 'application/json',
    },
  });
}

// Provider configs
const PROVIDERS = {
  orcarouter: { name: 'OrcaRouter', base: 'https://api.orcarouter.ai/v1', models: ['orcarouter/free','deepseek/deepseek-v4-flash-free'] },
  openrouter: { name: 'OpenRouter', base: 'https://openrouter.ai/api/v1', models: ['deepseek/deepseek-chat-v3-0324:free'], headers: {'HTTP-Referer':'https://lamhah.academy','X-Title':'Lamhah Academy'} },
  groq: { name: 'Groq', base: 'https://api.groq.com/openai/v1', models: ['llama-3.3-70b-versatile','llama-3.1-8b-instant'] },
  gemini: { name: 'Google Gemini', base: 'gemini', models: ['gemini-2.5-flash','gemini-2.0-flash'] },
  xai: { name: 'xAI Grok', base: 'https://api.x.ai/v1', models: ['grok-2-1212'] },
};

function detectProvider(key) {
  const k = key.trim();
  if (k.startsWith('sk-orca-')) return 'orcarouter';
  if (k.startsWith('sk-or-v1-') || k.startsWith('sk-or-v0-')) return 'openrouter';
  if (k.startsWith('gsk_')) return 'groq';
  if (k.startsWith('AIza') || k.startsWith('AQ.')) return 'gemini';
  if (k.startsWith('xai-') || k.startsWith('xpl_') || k.startsWith('grok_')) return 'xai';
  // For generic sk-, try openrouter first (most likely to accept any sk- key)
  if (k.startsWith('sk-')) return 'openrouter';
  return 'gemini';
}

async function testOA(base, key, model, headers, timeoutMs) {
  try {
    const ctl = new AbortController();
    const tm = setTimeout(() => ctl.abort(), timeoutMs);
    const r = await fetch(base + '/chat/completions', {
      method: 'POST',
      headers: Object.assign({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ' + key,
      }, headers || {}),
      body: JSON.stringify({
        model: model,
        messages: [{ role: 'user', content: 'Hi' }],
        max_tokens: 1,
      }),
      signal: ctl.signal,
    });
    clearTimeout(tm);
    if (r.ok) return true;
    const txt = await r.text();
    const lower = txt.toLowerCase();
    // Check if it's an auth error
    if (r.status === 401 || r.status === 403) return false;
    if (lower.indexOf('api key') >= 0 || lower.indexOf('unauthorized') >= 0 ||
        lower.indexOf('incorrect api key') >= 0 || lower.indexOf('invalid api key') >= 0 ||
        lower.indexOf('authentication') >= 0) {
      if (lower.indexOf('model') < 0) return false;
    }
    // If not auth error, key is valid but model might not be
    if (r.status === 400 || r.status === 404 || r.status === 429) {
      if (lower.indexOf('api key') < 0 && lower.indexOf('unauthorized') < 0 && lower.indexOf('auth') < 0) {
        return true;
      }
    }
    return false;
  } catch (e) {
    return false;
  }
}

async function testGem(key, model, timeoutMs) {
  try {
    const ctl = new AbortController();
    const tm = setTimeout(() => ctl.abort(), timeoutMs);
    const r = await fetch('https://generativelanguage.googleapis.com/v1beta/models/' + model + ':generateContent?key=' + encodeURIComponent(key), {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        contents: [{ role: 'user', parts: [{ text: 'Hi' }] }],
        generationConfig: { maxOutputTokens: 1 },
      }),
      signal: ctl.signal,
    });
    clearTimeout(tm);
    if (r.ok) return true;
    const txt = await r.text();
    const lower = txt.toLowerCase();
    if (lower.indexOf('api key') >= 0 || lower.indexOf('not valid') >= 0 || lower.indexOf('invalid') >= 0) return false;
    return false;
  } catch (e) {
    return false;
  }
}

Deno.serve(async function handler(req) {
  // Always handle OPTIONS for CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization, apikey',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Max-Age': '86400',
    }});
  }

  try {
    let body;
    try {
      body = await req.json();
    } catch (e) {
      return jsonResponse({ success: false, error: 'طلب غير صالح' }, 400);
    }

    var apiKey = '';
    if (body && typeof body === 'object') {
      apiKey = (body.apiKey || body.api_key || '').toString().trim();
    }

    if (!apiKey || apiKey.length < 8) {
      return jsonResponse({ success: false, error: 'مفتاح API غير صالح' }, 400);
    }

    // Detect provider from key
    var provId = detectProvider(apiKey);
    var prov = PROVIDERS[provId];

    if (!prov) {
      return jsonResponse({ success: false, error: 'مزود غير معروف' }, 400);
    }

    // Test each model with 6 second timeout (sequential for reliability)
    var workingModel = null;
    for (var i = 0; i < prov.models.length; i++) {
      var m = prov.models[i];
      var ok = false;
      if (prov.base === 'gemini') {
        ok = await testGem(apiKey, m, 6000);
      } else {
        ok = await testOA(prov.base, apiKey, m, prov.headers || {}, 6000);
      }
      if (ok) {
        workingModel = m;
        break;
      }
    }

    if (workingModel) {
      var baseUrl = prov.base === 'gemini' ? 'https://generativelanguage.googleapis.com/v1beta' : prov.base;
      var fmt = prov.base === 'gemini' ? 'gemini' : 'openai';
      return jsonResponse({
        success: true,
        provider: provId,
        providerName: prov.name,
        baseUrl: baseUrl,
        model: workingModel,
        format: fmt,
        message: 'تم الاتصال بنجاح مع ' + prov.name,
      });
    }

    return jsonResponse({
      success: false,
      error: 'المفتاح غير صالح لـ ' + prov.name + '. تأكد من نسخ المفتاح كاملاً.',
    });

  } catch (err) {
    var errMsg = 'خطأ داخلي';
    try { errMsg = err && err.message ? err.message.toString() : String(err); } catch(e) {}
    return jsonResponse({ success: false, error: errMsg }, 500);
  }
});
