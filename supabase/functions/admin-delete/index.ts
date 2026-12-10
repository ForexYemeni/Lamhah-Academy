// admin-delete: safely delete a user/course/case with service-role privileges
// (cascading the deletion to auth.users where needed). CORS-enabled.
import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.3';
const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods': 'POST, OPTIONS', 'Access-Control-Max-Age': '86400' };
function json(body, status = 200) { return new Response(JSON.stringify(body), { status, headers: { ...CORS, 'Content-Type': 'application/json; charset=utf-8' } }); }
serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  try {
    const authHeader = req.headers.get('Authorization') || '';
    const anonKey = req.headers.get('apikey') || '';
    const url = Deno.env.get('SUPABASE_URL');
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    const client = createClient(url, anonKey, { global: { headers: { Authorization: authHeader } } });
    const { data: { user }, error: ae } = await client.auth.getUser();
    if (ae || !user) return json({ ok: false, error: 'auth_required' }, 401);
    const { data: profile } = await client.from('profiles').select('role').eq('id', user.id).maybeSingle();
    const prole = profile ? profile.role : '';
    if (prole !== 'admin' && prole !== 'superadmin') return json({ ok: false, error: 'forbidden' }, 403);
    let body = {};
    try { body = await req.json(); } catch {}
    const entity = body.entity, id = body.id;
    if (!entity || !id) return json({ ok: false, error: 'entity and id required' }, 400);
    const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
    let e = null;
    if (entity === 'student' || entity === 'instructor') {
      ({ error: e } = await admin.from('profiles').delete().eq('id', id));
      if (!e) ({ error: e } = await admin.auth.admin.deleteUser(id));
    } else if (entity === 'course') {
      ({ error: e } = await admin.from('courses').delete().eq('id', id));
    } else if (entity === 'medical_case') {
      ({ error: e } = await admin.from('medical_cases').delete().eq('id', id));
    } else if (entity === 'payment_method') {
      ({ error: e } = await admin.from('payment_methods').delete().eq('id', id));
    } else if (entity === 'payment_order') {
      ({ error: e } = await admin.from('payment_orders').delete().eq('id', id));
    } else {
      return json({ ok: false, error: 'unknown entity' }, 400);
    }
    if (e) return json({ ok: false, error: e.message }, 500);
    return json({ ok: true });
  } catch (err) {
    return json({ ok: false, error: String(err && err.message || err) }, 500);
  }
});
