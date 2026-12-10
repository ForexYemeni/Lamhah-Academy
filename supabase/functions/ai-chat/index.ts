// ai-chat: proxy chat requests to xAI with entitlement checks and daily limits.
// Includes full CORS headers for GitHub Pages / Netlify / local dev.
import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.3';

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type, x-application-authorization',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS, PUT, DELETE',
  'Access-Control-Max-Age': '86400',
};
function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json; charset=utf-8' },
  });
}

const XAI_URL = 'https://api.x.ai/v1/chat/completions';
const DAILY_LIMIT_FREE = 20;
const DAILY_LIMIT_PREMIUM = 200;

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  try {
    const authHeader = req.headers.get('Authorization') || '';
    const anonKey = req.headers.get('apikey') || '';
    const url = Deno.env.get('SUPABASE_URL')!;
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    const client = createClient(url, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user }, error: ae } = await client.auth.getUser();
    if (ae || !user) return json({ error: 'auth_required' }, 401);

    const { data: toggle } = await client
      .from('system_toggles')
      .select('is_enabled')
      .eq('key', 'ai_enabled')
      .maybeSingle();
    if (!(toggle as { is_enabled?: boolean } | null)?.is_enabled) {
      return json({ error: 'ai_disabled' }, 403);
    }

    const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
    const { data: settings } = await admin
      .from('platform_settings')
      .select('ai_api_key, ai_connected, ai_model')
      .eq('id', 1)
      .maybeSingle();
    const s = settings as { ai_api_key?: string; ai_connected?: boolean; ai_model?: string } | null;
    if (!s?.ai_connected || !s?.ai_api_key) {
      return json({ error: 'ai_not_connected' }, 503);
    }

    const { data: prof } = await client
      .from('profiles')
      .select('role, subscription_tier')
      .eq('id', user.id)
      .maybeSingle();
    const p = prof as { role?: string; subscription_tier?: string } | null;
    const isAdmin = p?.role === 'admin' || p?.role === 'superadmin';
    const isPremium = isAdmin || p?.subscription_tier === 'premium' || p?.subscription_tier === 'pro';
    const dailyLimit = isPremium ? DAILY_LIMIT_PREMIUM : DAILY_LIMIT_FREE;

    const today = new Date().toISOString().slice(0, 10);
    const { data: usageRow } = await admin
      .from('ai_daily_usage')
      .select('messages_used')
      .eq('user_id', user.id)
      .eq('usage_date', today)
      .maybeSingle();
    const used = ((usageRow as { messages_used?: number } | null)?.messages_used) ?? 0;
    if (used >= dailyLimit && !isAdmin) {
      return json({ error: 'daily_limit_reached' }, 429);
    }

    let body: { message?: string; history?: Array<{ role: string; content: string }> } = {};
    try { body = await req.json(); } catch {}
    const userMessage = (body.message || '').trim();
    if (!userMessage) return json({ error: 'empty_message' }, 400);
    const history = Array.isArray(body.history) ? body.history.slice(-20) : [];

    const messages: Array<{ role: string; content: string }> = [
      {
        role: 'system',
        content:
          'أنت مساعد طبي تعليمي ذكي تابع لأكاديمية لمحة الطبية. أجب باللغة العربية الفصحى الواضحة، وكن دقيقاً طبياً ومفيداً. قدم إجابات تعليمية توضح المفاهيم الطبية ببساطة مع التأكيد على أن المعلومات لأغراض تعليمية ولا تغني عن استشارة الطبيب.',
      },
      ...history.map((m) => ({ role: m.role || 'user', content: String(m.content || '') })),
      { role: 'user', content: userMessage },
    ];

    let reply = '';
    let totalTokens = 0;
    try {
      const resp = await fetch(XAI_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${s.ai_api_key}`,
        },
        body: JSON.stringify({
          model: s.ai_model || 'grok-2-1212',
          messages,
          temperature: 0.5,
          max_tokens: 1024,
        }),
      });
      if (!resp.ok) {
        const txt = await resp.text();
        let detail = txt.slice(0, 300);
        try { detail = JSON.parse(txt)?.error?.message || detail; } catch {}
        return json({ error: 'upstream_error', detail }, 502);
      }
      const data = await resp.json();
      reply = data?.choices?.[0]?.message?.content || '';
      totalTokens = data?.usage?.total_tokens ?? 0;
    } catch (e) {
      return json({ error: 'upstream_error', detail: (e as Error).message }, 502);
    }

    // Upsert usage
    await admin
      .from('ai_daily_usage')
      .upsert(
        {
          user_id: user.id,
          usage_date: today,
          messages_used: used + 1,
          total_tokens: totalTokens,
        },
        { onConflict: 'user_id,usage_date' },
      );

    // Log the message
    try {
      await admin.from('ai_usage_log').insert({
        user_id: user.id,
        user_message: userMessage.slice(0, 2000),
        assistant_reply: reply.slice(0, 4000),
        tokens_used: totalTokens,
      });
    } catch {}

    return json({ reply });
  } catch (e) {
    return json({ error: 'internal_error', detail: (e as Error).message }, 500);
  }
});
