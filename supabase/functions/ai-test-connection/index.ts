// ai-test-connection: validate an xAI API key (optionally save it) and return
// whether the connection works. Runs with service role so it can read/write
// platform_settings.ai_api_key. Includes full CORS headers.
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
const DEFAULT_MODEL = 'grok-2-1212';

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  try {
    const authHeader = req.headers.get('Authorization') || '';
    const anonKey = req.headers.get('apikey') || '';
    const url = Deno.env.get('SUPABASE_URL')!;
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    // 1) Verify the caller is a logged-in admin.
    const client = createClient(url, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user }, error: ae } = await client.auth.getUser();
    if (ae || !user) return json({ ok: false, message: 'يجب تسجيل الدخول' }, 401);

    const { data: profile } = await client
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .maybeSingle();
    const role = (profile as { role?: string } | null)?.role;
    if (role !== 'admin' && role !== 'superadmin') {
      return json({ ok: false, message: 'للمديرين فقط' }, 403);
    }

    // 2) Parse body.
    let body: { api_key?: string } = {};
    try { body = await req.json(); } catch { /* no body */ }

    // 3) Admin client to read/write platform_settings.
    const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

    let apiKey = (body.api_key || '').trim();
    if (apiKey) {
      await admin
        .from('platform_settings')
        .update({
          ai_api_key: apiKey,
          ai_provider: 'xai',
          ai_model: DEFAULT_MODEL,
          updated_at: new Date().toISOString(),
        })
        .eq('id', 1);
    } else {
      const { data: s } = await admin
        .from('platform_settings')
        .select('ai_api_key')
        .eq('id', 1)
        .maybeSingle();
      apiKey = ((s as { ai_api_key?: string } | null)?.ai_api_key || '').trim();
    }

    if (!apiKey) {
      await admin.from('platform_settings').update({ ai_connected: false }).eq('id', 1);
      return json({
        ok: false,
        message: 'لا يوجد مفتاح محفوظ. الصق مفتاح xAI (يبدأ بـ xpl_) ثم اضغط "حفظ المفتاح واختبار الاتصال".',
      });
    }
    if (!apiKey.startsWith('xpl_')) {
      await admin.from('platform_settings').update({ ai_connected: false }).eq('id', 1);
      return json({ ok: false, message: 'المفتاح لا يبدو صالحاً لـ xAI (يجب أن يبدأ بـ xpl_).' });
    }

    // 4) Test xAI.
    let model = DEFAULT_MODEL;
    let ok = false;
    let message = '';
    try {
      const resp = await fetch(XAI_URL, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${apiKey}` },
        body: JSON.stringify({
          model: DEFAULT_MODEL,
          messages: [{ role: 'user', content: 'ping' }],
          max_tokens: 5,
          temperature: 0,
        }),
      });
      if (!resp.ok) {
        const txt = await resp.text();
        let detail = txt.slice(0, 300);
        try { detail = JSON.parse(txt)?.error?.message || detail; } catch {}
        message = `xAI رد بخطأ ${resp.status}: ${detail}`;
      } else {
        const data = await resp.json();
        model = data?.model || DEFAULT_MODEL;
        ok = true;
      }
    } catch (e) {
      message = `فشل الاتصال بـ xAI: ${(e as Error).message}`;
    }

    await admin
      .from('platform_settings')
      .update({ ai_connected: ok, ai_model: model, updated_at: new Date().toISOString() })
      .eq('id', 1);

    return ok ? json({ ok: true, model, provider: 'xai' }) : json({ ok: false, message });
  } catch (e) {
    return json({ ok: false, message: `خطأ داخلي: ${(e as Error).message}` }, 500);
  }
});
