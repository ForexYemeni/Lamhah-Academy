// ai-chat v22 — UNIVERSAL AI chat handler
// Routes to the correct provider based on saved config (provider, base_url, model, format).
// Supports: openrouter, orcarouter, groq, gemini, xai, openai, fireworks, perplexity, deepseek, together, alibaba
// Accepts both new format {messages, systemPrompt, temperature, maxTokens}
// and legacy format {message, history} for backward compatibility.

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, apikey',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

// Per-provider fallback model lists (tried if primary model fails)
const FALLBACK_MODELS: Record<string, string[]> = {
  orcarouter: [
    'orcarouter/free',
    'deepseek/deepseek-v4-flash-free',
    'deepseek/deepseek-v4.1-flash-free',
    'deepseek/deepseek-v4-pro-free',
    'z-ai/glm-5.3-flash-free',
    'qwen/qwen3.8-27b-free',
  ],
  openrouter: [
    'deepseek/deepseek-chat-v3-0324:free',
    'meta-llama/llama-3.3-70b-instruct:free',
    'google/gemini-2.0-flash-exp:free',
    'qwen/qwen-2.5-72b-instruct:free',
    'deepseek/deepseek-r1-zero:free',
  ],
  groq: [
    'llama-3.3-70b-versatile',
    'llama-3.3-70b-specdec',
    'llama-3.1-8b-instant',
    'llama-3.2-3b-preview',
    'qwen-2.5-32b',
    'deepseek-r1-distill-llama-70b',
  ],
  gemini: [
    'gemini-2.5-flash',
    'gemini-2.0-flash',
    'gemini-1.5-flash',
  ],
  xai: [
    'grok-2-1212',
    'grok-3-mini-beta',
  ],
  openai: [
    'gpt-4o-mini',
    'gpt-3.5-turbo',
  ],
  fireworks: [
    'accounts/fireworks/models/llama-v3p1-8b-instruct',
    'accounts/fireworks/models/qwen2p5-72b-instruct',
  ],
  perplexity: [
    'sonar',
    'llama-3.1-sonar-small-128k-online',
  ],
  deepseek: [
    'deepseek-chat',
    'deepseek-reasoner',
  ],
  together: [
    'meta-llama/Llama-3.3-70B-Instruct-Turbo-Free',
    'deepseek-ai/DeepSeek-R1-Distill-Llama-70B-free',
  ],
  alibaba: [
    'qwen-plus',
    'qwen-turbo',
  ],
};

function getProviderHeaders(provider: string): Record<string, string> {
  const headers: Record<string, string> = {};
  if (provider === 'openrouter') {
    headers['HTTP-Referer'] = 'https://lamhah.academy';
    headers['X-Title'] = 'Lamhah Academy';
  }
  return headers;
}

async function callOpenAICompat(
  baseUrl: string,
  apiKey: string,
  model: string,
  messages: any[],
  temperature: number,
  maxTokens: number,
  extraHeaders: Record<string, string>,
  timeoutMs = 30000
): Promise<{ ok: boolean; text?: string; error?: string; status: number; retModel?: string }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(`${baseUrl}/chat/completions`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        ...extraHeaders,
      },
      body: JSON.stringify({
        model,
        messages,
        temperature,
        max_tokens: maxTokens,
      }),
      signal: controller.signal,
    });
    clearTimeout(timer);
    const text = await res.text();
    let json: any;
    try { json = JSON.parse(text); } catch { json = { error: { message: text } }; }
    if (!res.ok) {
      return { ok: false, status: res.status, error: json.error?.message || json.message || text };
    }
    const content = json.choices?.[0]?.message?.content || json.choices?.[0]?.text || '';
    const retModel = json.model || model;
    return { ok: true, status: res.status, text: content, retModel };
  } catch (e: any) {
    clearTimeout(timer);
    return { ok: false, status: 0, error: e.message || String(e) };
  }
}

async function callGemini(
  apiKey: string,
  model: string,
  messages: any[],
  systemPrompt: string,
  temperature: number,
  maxTokens: number,
  timeoutMs = 30000
): Promise<{ ok: boolean; text?: string; error?: string; status: number; retModel?: string }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const contents: any[] = [];
    for (const msg of messages) {
      if (msg.role === 'system') continue;
      contents.push({
        role: msg.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: typeof msg.content === 'string' ? msg.content : JSON.stringify(msg.content) }],
      });
    }
    // Ensure we end with a user message (Gemini requires alternating)
    if (contents.length > 0 && contents[contents.length - 1].role === 'model') {
      // Remove trailing assistant message if last
      while (contents.length > 0 && contents[contents.length - 1].role === 'model') {
        contents.pop();
      }
    }
    if (contents.length === 0) {
      return { ok: false, status: 400, error: 'No user messages' };
    }
    const body: any = {
      contents,
      generationConfig: {
        temperature,
        maxOutputTokens: maxTokens,
      },
    };
    if (systemPrompt) {
      body.systemInstruction = { parts: [{ text: systemPrompt }] };
    }
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`;
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    clearTimeout(timer);
    const text = await res.text();
    let json: any;
    try { json = JSON.parse(text); } catch { json = { error: { message: text } }; }
    if (!res.ok) {
      return { ok: false, status: res.status, error: json.error?.message || text };
    }
    const responseText = json.candidates?.[0]?.content?.parts?.map((p: any) => p.text).join('') || '';
    return { ok: true, status: res.status, text: responseText, retModel: model };
  } catch (e: any) {
    clearTimeout(timer);
    return { ok: false, status: 0, error: e.message || String(e) };
  }
}

async function getAiConfig(supabaseUrl: string, userAuthToken: string) {
  try {
    const res = await fetch(`${supabaseUrl}/rest/v1/rpc/get_ai_config_for_request`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'apikey': Deno.env.get('SUPABASE_ANON_KEY') || '',
        'Authorization': `Bearer ${userAuthToken}`,
      },
      body: JSON.stringify({}),
    });
    if (!res.ok) return null;
    const rows = await res.json();
    if (Array.isArray(rows) && rows.length > 0) return rows[0];
    if (rows && typeof rows === 'object' && !Array.isArray(rows)) return rows;
    return null;
  } catch { return null; }
}

// Also fetch system prompt and temperature from platform_settings for the chat call
async function getAiSettings(supabaseUrl: string, supabaseKey: string) {
  try {
    const res = await fetch(`${supabaseUrl}/rest/v1/platform_settings?id=eq.1&select=ai_temperature,ai_max_tokens,ai_system_prompt`, {
      headers: {
        'apikey': supabaseKey,
        'Authorization': `Bearer ${supabaseKey}`,
      },
    });
    if (!res.ok) return null;
    const rows = await res.json();
    if (Array.isArray(rows) && rows.length > 0) return rows[0];
    return null;
  } catch { return null; }
}

function isAuthError(status: number, msg: string): boolean {
  if (status === 401 || status === 403) return true;
  const m = msg.toLowerCase();
  return m.includes('api key') || m.includes('unauthorized') ||
         m.includes('invalid api key') || m.includes('incorrect api key') ||
         m.includes('authentication failed') || m.includes('invalid_authentication');
}

// Helper to decode JWT payload (no verification needed, we trust Supabase JWTs passed through)
function decodeJwt(token: string): any {
  try {
    const parts = token.replace(/^Bearer\s+/i, '').split('.');
    if (parts.length < 2) return null;
    const payload = JSON.parse(atob(parts[1].replace(/-/g, '+').replace(/_/g, '/')));
    return payload;
  } catch { return null; }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const supabaseUrl = Deno.env.get('SUPABASE_URL') || Deno.env.get('SB_URL') || '';
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || Deno.env.get('SB_SERVICE_ROLE_KEY') || '';
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') || '';

    // Extract user from Authorization header (JWT)
    const authHeader = req.headers.get('Authorization') || '';
    const jwt = decodeJwt(authHeader);
    const userId = jwt?.sub || '';

    if (!userId) {
      return new Response(JSON.stringify({ error: 'auth_required' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Parse messages: support both formats
    let messages: any[] = [];
    let systemPrompt = '';
    let temperature = 0.3;
    let maxTokens = 800;

    if (Array.isArray(body.messages)) {
      messages = body.messages;
      systemPrompt = body.systemPrompt || '';
      temperature = Number(body.temperature) || 0.3;
      maxTokens = Number(body.maxTokens) || 800;
    } else if (body.message) {
      // Legacy format: {message, history}
      const history = Array.isArray(body.history) ? body.history : [];
      messages = [...history, { role: 'user', content: body.message }];
    } else {
      return new Response(JSON.stringify({ error: 'رسالة مطلوبة' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (messages.length === 0) {
      return new Response(JSON.stringify({ error: 'الرسائل مطلوبة' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Get AI config (call with user's JWT so auth.uid() works)
    const userJwt = authHeader.replace(/^Bearer\s+/i, '');
    const config = await getAiConfig(supabaseUrl, userJwt);
    if (!config || !config.api_key) {
      return new Response(JSON.stringify({ error: 'لم يتم تكوين الذكاء الاصطناعي بعد. يرجى إضافة مفتاح API.' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (config.enabled !== true && config.enabled !== undefined) {
      return new Response(JSON.stringify({ error: 'ai_disabled' }), {
        status: 403,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
    if (config.connected !== true) {
      return new Response(JSON.stringify({ error: 'ai_not_connected' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Check daily limit
    const dailyLimit = Number(config.daily_limit) || 0;
    const dailyUsed = Number(config.daily_used) || 0;
    if (dailyLimit > 0 && dailyUsed >= dailyLimit) {
      return new Response(JSON.stringify({ error: 'daily_limit_reached' }), {
        status: 429,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Fetch additional settings (system prompt, temp, max_tokens) using service role
    const settings = await getAiSettings(supabaseUrl, supabaseServiceKey);
    if (settings) {
      systemPrompt = systemPrompt || (settings.ai_system_prompt || '');
      temperature = temperature || Number(settings.ai_temperature) || 0.3;
      maxTokens = maxTokens || Number(settings.ai_max_tokens) || 800;
    }

    const apiKey = config.api_key;
    const provider = config.provider || 'gemini';
    const baseUrl = config.base_url || 'https://generativelanguage.googleapis.com/v1beta';
    const savedModel = config.model;
    const format = config.format || (provider === 'gemini' ? 'gemini' : 'openai');
    const isGemini = format === 'gemini' || provider === 'gemini';

    // Build fallback model list
    const fallbackModels = [savedModel, ...(FALLBACK_MODELS[provider] || [])];
    const modelsToTry = [...new Set(fallbackModels.filter(Boolean))];

    // Separate system prompt from messages for providers that need it
    let chatMessages = messages;
    let sysMsg = systemPrompt;
    if (!isGemini) {
      // For OpenAI-compatible, prepend system message
      if (systemPrompt) {
        chatMessages = [{ role: 'system', content: systemPrompt }, ...messages];
        sysMsg = '';
      }
    }

    const extraHeaders = getProviderHeaders(provider);
    let lastError = '';
    let usedModel = '';

    for (const tryModel of modelsToTry) {
      const result = isGemini
        ? await callGemini(apiKey, tryModel, chatMessages, sysMsg, temperature, maxTokens)
        : await callOpenAICompat(baseUrl, apiKey, tryModel, chatMessages, temperature, maxTokens, extraHeaders);

      if (result.ok && result.text) {
        usedModel = result.retModel || tryModel;
        // Log usage (increment daily counter) — fire and forget
        fetch(`${supabaseUrl}/rest/v1/rpc/increment_ai_usage`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'apikey': supabaseServiceKey,
            'Authorization': `Bearer ${supabaseServiceKey}`,
          },
          body: JSON.stringify({
            p_uid: userId,
            p_model: usedModel,
            p_tokens: 0,
            p_cost: 0,
          }),
        }).catch(() => {});

        return new Response(JSON.stringify({
          reply: result.text,
          model: usedModel,
          provider,
        }), {
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        });
      }
      lastError = result.error || `HTTP ${result.status}`;
      if (isAuthError(result.status, lastError)) break;
    }

    // Log failure (increment_ai_usage always logs success=true, so we skip failure logging for simplicity)

    return new Response(JSON.stringify({ error: `فشل في الحصول على رد: ${lastError}` }), {
      status: 502,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });

  } catch (e: any) {
    return new Response(JSON.stringify({ error: e.message || String(e) }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
