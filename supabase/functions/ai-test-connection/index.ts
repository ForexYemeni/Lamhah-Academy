// ai-test-connection v22 — UNIVERSAL AI provider detector
// Auto-detects ANY AI provider from key prefix, probes in parallel, finds free models, saves config.
// Supported providers with distinctive prefixes:
//   sk-orca-       → OrcaRouter    (api.orcarouter.ai/v1)  FREE
//   sk-or-v1-      → OpenRouter    (openrouter.ai/api/v1)  FREE
//   gsk_           → Groq          (api.groq.com/openai/v1) FREE
//   AIza           → Google Gemini (generativelanguage.googleapis.com) FREE
//   AQ.            → Google Gemini (new format) FREE
//   xai-           → xAI Grok      (api.x.ai/v1)  PAID
//   sk-ant-        → Anthropic     (api.anthropic.com) PAID (different protocol)
//   pplx-          → Perplexity    (api.perplexity.ai)
//   fw_            → Fireworks     (api.fireworks.ai/inference/v1)
//   sk-proj-       → OpenAI (project key)
//   sk-svcacct-    → OpenAI (service account)
//   sk-admin-      → OpenAI (admin — cannot call inference)
//   sk-ws-         → Alibaba Qwen  (dashscope.aliyuncs.com/compatible-mode/v1)
//   Generic sk-    → PROBE: OpenRouter, OrcaRouter, Groq, OpenAI, DeepSeek, Fireworks, Together in parallel

type ProviderDef = {
  id: string;
  name: string;
  baseUrl: string;
  format: 'openai' | 'gemini';
  headers?: Record<string, string>;
  freeModels: string[];
  keyMatch: (key: string) => boolean;
};

// ─────────────────────────────────────────────────────────
// PROVIDER DEFINITIONS — ordered by prefix specificity
// ─────────────────────────────────────────────────────────
const PROVIDERS: ProviderDef[] = [
  {
    id: 'orcarouter',
    name: 'OrcaRouter',
    baseUrl: 'https://api.orcarouter.ai/v1',
    format: 'openai',
    freeModels: [
      'orcarouter/free',
      'deepseek/deepseek-v4-flash-free',
      'deepseek/deepseek-v4.1-flash-free',
      'deepseek/deepseek-v4-pro-free',
      'z-ai/glm-5.3-flash-free',
      'qwen/qwen3.8-27b-free',
      'google/gemini-2.5-flash',
      'openai/gpt-4o-mini',
    ],
    keyMatch: (k) => k.startsWith('sk-orca-'),
  },
  {
    id: 'openrouter',
    name: 'OpenRouter',
    baseUrl: 'https://openrouter.ai/api/v1',
    format: 'openai',
    headers: {
      'HTTP-Referer': 'https://lamhah.academy',
      'X-Title': 'Lamhah Academy',
    },
    freeModels: [
      'deepseek/deepseek-chat-v3-0324:free',
      'meta-llama/llama-3.3-70b-instruct:free',
      'google/gemini-2.0-flash-exp:free',
      'qwen/qwen-2.5-72b-instruct:free',
      'deepseek/deepseek-r1-zero:free',
    ],
    keyMatch: (k) => k.startsWith('sk-or-v1-') || k.startsWith('sk-or-v0-'),
  },
  {
    id: 'groq',
    name: 'Groq',
    baseUrl: 'https://api.groq.com/openai/v1',
    format: 'openai',
    freeModels: [
      'llama-3.3-70b-versatile',
      'llama-3.3-70b-specdec',
      'llama-3.1-8b-instant',
      'llama-3.2-3b-preview',
      'llama-3.2-1b-preview',
      'qwen-2.5-32b',
      'deepseek-r1-distill-llama-70b',
    ],
    keyMatch: (k) => k.startsWith('gsk_'),
  },
  {
    id: 'gemini',
    name: 'Google Gemini',
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    format: 'gemini',
    freeModels: [
      'gemini-2.5-flash',
      'gemini-2.0-flash',
      'gemini-1.5-flash',
    ],
    keyMatch: (k) => k.startsWith('AIza') || k.startsWith('AQ.'),
  },
  {
    id: 'xai',
    name: 'xAI Grok',
    baseUrl: 'https://api.x.ai/v1',
    format: 'openai',
    freeModels: [
      'grok-2-1212',
      'grok-3-mini-beta',
      'grok-3',
    ],
    keyMatch: (k) => k.startsWith('xai-'),
  },
  {
    id: 'fireworks',
    name: 'Fireworks AI',
    baseUrl: 'https://api.fireworks.ai/inference/v1',
    format: 'openai',
    freeModels: [
      'accounts/fireworks/models/llama-v3p1-8b-instruct',
      'accounts/fireworks/models/qwen2p5-72b-instruct',
      'accounts/fireworks/models/deepseek-v3',
    ],
    keyMatch: (k) => k.startsWith('fw_'),
  },
  {
    id: 'perplexity',
    name: 'Perplexity',
    baseUrl: 'https://api.perplexity.ai',
    format: 'openai',
    freeModels: [
      'sonar',
      'sonar-pro',
      'llama-3.1-sonar-small-128k-online',
    ],
    keyMatch: (k) => k.startsWith('pplx-'),
  },
  {
    id: 'alibaba',
    name: 'Alibaba Qwen',
    baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
    format: 'openai',
    freeModels: [
      'qwen-plus',
      'qwen-turbo',
      'qwen-long',
    ],
    keyMatch: (k) => k.startsWith('sk-ws-'),
  },
  {
    id: 'openai',
    name: 'OpenAI',
    baseUrl: 'https://api.openai.com/v1',
    format: 'openai',
    freeModels: [
      'gpt-4o-mini',
      'gpt-3.5-turbo',
    ],
    keyMatch: (k) => k.startsWith('sk-proj-') || k.startsWith('sk-svcacct-') || k.startsWith('sk-admin-'),
  },
];

// Providers to PROBE for generic sk- keys (ambiguous)
const GENERIC_SK_PROVIDERS: ProviderDef[] = [
  // Try OrcaRouter first (sk-orca- is caught above, but plain sk- might be OrcaRouter too?)
  // Actually no — OrcaRouter always uses sk-orca-. Skip it.
  ...PROVIDERS.filter(p => ['openrouter', 'orcarouter', 'groq', 'openai', 'fireworks'].includes(p.id)),
  // Add DeepSeek (uses generic sk-)
  {
    id: 'deepseek',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com/v1',
    format: 'openai' as const,
    freeModels: ['deepseek-chat', 'deepseek-reasoner'],
    keyMatch: () => false,
  },
  // Add Together AI
  {
    id: 'together',
    name: 'Together AI',
    baseUrl: 'https://api.together.xyz/v1',
    format: 'openai' as const,
    freeModels: [
      'meta-llama/Llama-3.3-70B-Instruct-Turbo-Free',
      'deepseek-ai/DeepSeek-R1-Distill-Llama-70B-free',
    ],
    keyMatch: () => false,
  },
];

// ─────────────────────────────────────────────────────────
// TEST HELPERS
// ─────────────────────────────────────────────────────────

async function testOpenAICompat(
  baseUrl: string,
  apiKey: string,
  model: string,
  extraHeaders?: Record<string, string>,
  timeoutMs = 8000
): Promise<{ ok: boolean; status: number; error?: string; body?: any }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(`${baseUrl}/chat/completions`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${apiKey}`,
        ...extraHeaders,
      },
      body: JSON.stringify({
        model,
        messages: [{ role: 'user', content: 'Hi' }],
        max_tokens: 1,
      }),
      signal: controller.signal,
    });
    clearTimeout(timer);
    const text = await res.text();
    let json: any = {};
    try { json = JSON.parse(text); } catch { /* */ }
    if (res.ok || res.status === 400 || res.status === 429) {
      // 400 can mean model error but auth is OK; 429 is rate limit (auth OK)
      // Check if error is about auth or model
      const errMsg = (json.error?.message || text || '').toLowerCase();
      const isAuthError = res.status === 401 || res.status === 403 ||
        errMsg.includes('api key') || errMsg.includes('unauthorized') ||
        errMsg.includes('invalid') && (errMsg.includes('key') || errMsg.includes('auth')) ||
        errMsg.includes('incorrect api key') || errMsg.includes('authentication');
      const isModelError = errMsg.includes('model') && (errMsg.includes('not found') || errMsg.includes('does not exist') || errMsg.includes('invalid') || errMsg.includes('unavailable'));
      if (isAuthError && res.status !== 429) {
        return { ok: false, status: res.status, error: json.error?.message || text };
      }
      if (isModelError || res.ok || res.status === 429) {
        return { ok: true, status: res.status, body: json };
      }
      return { ok: false, status: res.status, error: json.error?.message || text };
    }
    return { ok: false, status: res.status, error: json.error?.message || text };
  } catch (e: any) {
    clearTimeout(timer);
    return { ok: false, status: 0, error: e.message || String(e) };
  }
}

async function testGemini(
  apiKey: string,
  model: string,
  timeoutMs = 8000
): Promise<{ ok: boolean; status: number; error?: string; body?: any }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`;
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        contents: [{ role: 'user', parts: [{ text: 'Hi' }] }],
        generationConfig: { maxOutputTokens: 1 },
      }),
      signal: controller.signal,
    });
    clearTimeout(timer);
    const text = await res.text();
    let json: any = {};
    try { json = JSON.parse(text); } catch { /* */ }
    if (res.ok) return { ok: true, status: res.status, body: json };
    const errMsg = (json.error?.message || text || '').toLowerCase();
    const isAuthError = res.status === 400 && (errMsg.includes('api key') || errMsg.includes('invalid') || errMsg.includes('not valid'));
    const isModelError = errMsg.includes('model') && (errMsg.includes('not found') || errMsg.includes('not found') || errMsg.includes('deprecated'));
    if (isAuthError) return { ok: false, status: res.status, error: json.error?.message || text };
    if (isModelError) return { ok: true, status: res.status, body: json, error: 'model_not_found' };
    return { ok: false, status: res.status, error: json.error?.message || text };
  } catch (e: any) {
    clearTimeout(timer);
    return { ok: false, status: 0, error: e.message || String(e) };
  }
}

// Try to discover models via /v1/models endpoint
async function discoverModels(
  baseUrl: string,
  apiKey: string,
  extraHeaders?: Record<string, string>,
  timeoutMs = 10000
): Promise<string[]> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(`${baseUrl}/models`, {
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        ...extraHeaders,
      },
      signal: controller.signal,
    });
    clearTimeout(timer);
    if (!res.ok) return [];
    const json = await res.json();
    const models: string[] = (json.data || []).map((m: any) => m.id).filter(Boolean);
    // Filter for free models first
    const freeModels = models.filter((m: string) =>
      m.includes(':free') || m.includes('-free') || m.includes('/free') ||
      m.toLowerCase().includes('free')
    );
    return freeModels.length > 0 ? freeModels : models;
  } catch {
    clearTimeout(timer);
    return [];
  }
}

async function testProvider(
  provider: ProviderDef,
  apiKey: string
): Promise<{ provider: ProviderDef; workingModel: string | null; error: string | null; tested: string[] }> {
  // Try model discovery first for OpenAI-compatible providers
  let modelsToTry = [...provider.freeModels];

  if (provider.format === 'openai') {
    const discovered = await discoverModels(provider.baseUrl, apiKey, provider.headers);
    if (discovered.length > 0) {
      // Prioritize discovered free models, then our list
      const discoveredSet = new Set(discovered);
      const ourFree = provider.freeModels.filter(m => discoveredSet.has(m));
      const otherDiscovered = discovered.filter(m => !provider.freeModels.includes(m));
      modelsToTry = [...ourFree, ...otherDiscovered, ...provider.freeModels];
    }
  }

  // Try each model
  const tested: string[] = [];
  for (const model of modelsToTry) {
    tested.push(model);
    const result = provider.format === 'gemini'
      ? await testGemini(apiKey, model)
      : await testOpenAICompat(provider.baseUrl, apiKey, model, provider.headers);

    if (result.ok && result.error !== 'model_not_found') {
      return { provider, workingModel: model, error: null, tested };
    }
    // If model not found, continue to next model
    // If auth error, no need to try more models for this provider
    const errLower = (result.error || '').toLowerCase();
    if (result.status === 401 || result.status === 403 ||
        errLower.includes('api key') || errLower.includes('unauthorized') ||
        errLower.includes('invalid api key') || errLower.includes('incorrect api key') ||
        errLower.includes('authentication') || errLower.includes('auth failed')) {
      // Check if it's specifically a model error vs auth error
      if (!errLower.includes('model')) {
        return { provider, workingModel: null, error: result.error || `Auth failed (${result.status})`, tested };
      }
    }
  }

  return { provider, workingModel: null, error: 'All models failed', tested };
}

// ─────────────────────────────────────────────────────────
// MAIN HANDLER
// ─────────────────────────────────────────────────────────
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, apikey',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function buildCorsResponse(body: any, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const apiKey = body.apiKey || body.api_key || '';
    if (!apiKey || typeof apiKey !== 'string' || apiKey.length < 8) {
      return buildCorsResponse({ success: false, error: 'مفتاح API غير صالح' }, 400);
    }

    const key = apiKey.trim();

    // Build ordered list of providers to test
    let candidates: ProviderDef[] = [];
    const errors: { provider: string; error: string }[] = [];

    // First, find exact prefix matches
    const exactMatches = PROVIDERS.filter(p => p.keyMatch(key));
    if (exactMatches.length > 0) {
      candidates = exactMatches;
    }

    // For generic sk- keys (not matched by specific prefixes), probe multiple providers
    if (candidates.length === 0 && key.startsWith('sk-')) {
      candidates = GENERIC_SK_PROVIDERS;
    }

    // If still no candidates (unrecognized prefix), try generic sk- probe list
    if (candidates.length === 0) {
      candidates = [...GENERIC_SK_PROVIDERS];
    }

    // Also add Gemini if key looks like it could be Google (long alphanumeric with no prefix)
    if (!key.startsWith('sk-') && !key.startsWith('gsk_') && !key.startsWith('xai-') &&
        !key.startsWith('pplx-') && !key.startsWith('fw_') && !key.startsWith('hf_') &&
        !key.startsWith('sk-ant-')) {
      const gemini = PROVIDERS.find(p => p.id === 'gemini');
      if (gemini && !candidates.find(c => c.id === 'gemini')) {
        candidates = [gemini, ...candidates];
      }
    }

    // Test providers in parallel (with concurrency limit of 4)
    const BATCH_SIZE = 4;
    let success: { provider: ProviderDef; model: string } | null = null;

    for (let i = 0; i < candidates.length; i += BATCH_SIZE) {
      const batch = candidates.slice(i, i + BATCH_SIZE);
      const results = await Promise.all(batch.map(p => testProvider(p, key)));

      for (const result of results) {
        if (result.workingModel) {
          success = { provider: result.provider, model: result.workingModel };
          break;
        } else {
          errors.push({
            provider: result.provider.name,
            error: result.error || 'Unknown error',
          });
        }
      }
      if (success) break;
    }

    if (success) {
      // Success! We found a working provider and model.
      // The client (Flutter) will save this config via admin_set_ai_status.
      return buildCorsResponse({
        success: true,
        provider: success.provider.id,
        providerName: success.provider.name,
        baseUrl: success.provider.baseUrl,
        model: success.model,
        format: success.provider.format,
        message: `تم الاتصال بنجاح مع ${success.provider.name} باستخدام موديل ${success.model}`,
      });
    }

    // All providers failed
    return buildCorsResponse({
      success: false,
      error: 'فشل الاتصال بجميع مزودي الخدمة. تأكد من صحة المفتاح.',
      errors,
      testedProviders: candidates.map(c => c.name),
    }, 200);

  } catch (e: any) {
    return buildCorsResponse({ success: false, error: e.message || String(e) }, 500);
  }
});
