// admin-delete: safe cascading delete with service role. verify_jwt=false with manual CORS.
import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
var CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods': 'POST, OPTIONS' };
function json(body, status) { status = status || 200; return new Response(JSON.stringify(body), { status: status, headers: Object.assign({}, CORS, { 'Content-Type': 'application/json' }) }); }
serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  try {
    var authHeader = req.headers.get('Authorization') || '';
    var anonKey = req.headers.get('apikey') || '';
    var url = Deno.env.get('SUPABASE_URL') || '';
    var serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') || '';
    var client = createClient(url, anonKey, { global: { headers: { Authorization: authHeader } } });
    var uRes = await client.auth.getUser();
    if (uRes.error || !uRes.data.user) return json({ ok: false, error: 'auth_required' }, 401);
    var user = uRes.data.user;
    var pRes = await client.from('profiles').select('role').eq('id', user.id).maybeSingle();
    var role = (pRes.data && pRes.data.role) || '';
    if (role !== 'admin' && role !== 'superadmin') return json({ ok: false, error: 'forbidden' }, 403);
    var bodyObj = {}; try { bodyObj = await req.json(); } catch (_) {}
    var entity = bodyObj.entity, id = bodyObj.id;
    if (!entity || !id) return json({ ok: false, error: 'entity and id required' }, 400);
    var admin = createClient(url, serviceKey, { auth: { persistSession: false } });
    var err = null;
    if (entity === 'student' || entity === 'instructor') {
      var r1 = await admin.from('profiles').delete().eq('id', id); err = r1.error;
      if (!err) { var r2 = await admin.auth.admin.deleteUser(id); err = r2.error; }
    } else if (entity === 'course') { var r = await admin.from('courses').delete().eq('id', id); err = r.error; }
    else if (entity === 'medical_case') { var r = await admin.from('medical_cases').delete().eq('id', id); err = r.error; }
    else if (entity === 'payment_method') { var r = await admin.from('payment_methods').delete().eq('id', id); err = r.error; }
    else if (entity === 'payment_order') { var r = await admin.from('payment_orders').delete().eq('id', id); err = r.error; }
    else if (entity === 'community_post') { var r = await admin.from('community_posts').delete().eq('id', id); err = r.error; }
    else return json({ ok: false, error: 'unknown entity: ' + entity }, 400);
    if (err) return json({ ok: false, error: err.message || String(err) }, 500);
    return json({ ok: true });
  } catch (e) { return json({ ok: false, error: e.message || String(e) }, 500); }
});
