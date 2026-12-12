-- =====================================================================
-- 20261212120000_security_hardening.sql
-- Live security hardening — applied to production project
-- ebsnhvrdabbvtcmzenqo via the Management API on 2026-12-12.
-- This file documents the EXACT SQL executed, so the repository and
-- the live database stay in sync (infra-as-code).
--
-- Fixes included:
--   F1. get_ai_config_for_service(): NEW service-role-only RPC that
--       exposes the provider API key to Edge Functions only.
--   F2. get_ai_config_for_request(): raw provider key is no longer
--       returned to clients — only a masked preview (UI compatible).
--   F3. increment_ai_usage(): two duplicate overloads consolidated into
--       one atomic, capped function; uid derived from auth.uid() so a
--       caller can never count usage against another user; EXECUTE
--       revoked from anon/authenticated (service role only).
--   F4. get_ai_entitlement(): scoped to auth.uid() — users can only
--       query their own entitlement.
--   F5. ai_daily_usage: dropped ai_daily_own_all (ALL policy) that let
--       users reset their own quota counter (quota bypass).
--   F6. library_purchases_insert: INSERT now requires status='pending'
--       and the exact item price — blocks self-approving paid purchases
--       and price manipulation. Approval stays admin-only.
--   F7+F8. platform_settings.ai_api_key: a TABLE-level SELECT grant made
--       the old column-level REVOKE ineffective (an empty column ACL
--       falls back to the table ACL in PostgreSQL). Reads are now
--       explicit column-level grants; ai_api_key has NO SELECT for any
--       client role, only UPDATE (admin panel, gated by RLS is_admin()).
-- =====================================================================

-- =========================================================
-- F1. Service-role-only AI config RPC (Edge Functions path)
-- =========================================================
CREATE OR REPLACE FUNCTION public.get_ai_config_for_service(p_uid uuid DEFAULT NULL)
RETURNS TABLE(enabled boolean, connected boolean, api_key text, model text, provider text,
              base_url text, format text, daily_limit integer, daily_used integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO public
AS $fn$
DECLARE
  v_role text;
  v_limit integer := 20;
  v_used integer := 0;
BEGIN
  -- Only the service role (Edge Functions) may call this. Never clients.
  IF coalesce(auth.role(), '') IS DISTINCT FROM 'service_role' THEN
    RAISE EXCEPTION 'service_role_only';
  END IF;
  IF p_uid IS NOT NULL THEN
    SELECT role INTO v_role FROM public.profiles WHERE id = p_uid;
    v_role := COALESCE(v_role, 'student');
    IF v_role IN ('admin','superadmin') THEN v_limit := 9999;
    ELSIF v_role = 'instructor' THEN v_limit := 100;
    END IF;
    SELECT COALESCE(messages_used,0) INTO v_used FROM public.ai_daily_usage
      WHERE user_id = p_uid AND usage_date = (now() AT TIME ZONE 'UTC')::date;
  END IF;
  RETURN QUERY SELECT
    (COALESCE((SELECT is_enabled FROM public.system_toggles WHERE key='ai_enabled'), false))::boolean AS enabled,
    COALESCE(s.ai_connected, false) AS connected,
    s.ai_api_key::text AS api_key,
    COALESCE(NULLIF(s.ai_model,''), 'gemini-2.0-flash')::text AS model,
    COALESCE(NULLIF(s.ai_provider,''),
      CASE
        WHEN s.ai_api_key LIKE 'sk-orca-%' THEN 'orcarouter'
        WHEN s.ai_api_key LIKE 'sk-or-v1-%' OR s.ai_api_key LIKE 'sk-or-v0-%' THEN 'openrouter'
        WHEN s.ai_api_key LIKE 'gsk_%' THEN 'groq'
        WHEN s.ai_api_key LIKE 'xai-%' OR s.ai_api_key LIKE 'xpl_%' OR s.ai_api_key LIKE 'grok_%' THEN 'xai'
        WHEN s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%' THEN 'gemini'
        WHEN s.ai_api_key LIKE 'fw_%' THEN 'fireworks'
        WHEN s.ai_api_key LIKE 'pplx-%' THEN 'perplexity'
        WHEN s.ai_api_key LIKE 'sk-ws-%' THEN 'alibaba'
        WHEN s.ai_api_key LIKE 'sk-proj-%' OR s.ai_api_key LIKE 'sk-svcacct-%' THEN 'openai'
        ELSE 'openrouter' END)::text AS provider,
    COALESCE(NULLIF(s.ai_base_url,''),
      CASE
        WHEN s.ai_provider = 'orcarouter' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'sk-orca-%') THEN 'https://api.orcarouter.ai/v1'
        WHEN s.ai_provider = 'openrouter' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'sk-or-v1-%' OR s.ai_api_key LIKE 'sk-or-v0-%')) THEN 'https://openrouter.ai/api/v1'
        WHEN s.ai_provider = 'groq' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'gsk_%') THEN 'https://api.groq.com/openai/v1'
        WHEN s.ai_provider = 'gemini' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%')) THEN 'https://generativelanguage.googleapis.com/v1beta'
        WHEN s.ai_provider = 'xai' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'xai-%' OR s.ai_api_key LIKE 'xpl_%' OR s.ai_api_key LIKE 'grok_%')) THEN 'https://api.x.ai/v1'
        WHEN s.ai_provider = 'fireworks' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'fw_%') THEN 'https://api.fireworks.ai/inference/v1'
        WHEN s.ai_provider = 'perplexity' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'pplx-%') THEN 'https://api.perplexity.ai'
        WHEN s.ai_provider = 'deepseek' THEN 'https://api.deepseek.com/v1'
        WHEN s.ai_provider = 'together' THEN 'https://api.together.xyz/v1'
        WHEN s.ai_provider = 'alibaba' THEN 'https://dashscope.aliyuncs.com/compatible-mode/v1'
        WHEN s.ai_provider = 'openai' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'sk-proj-%' OR s.ai_api_key LIKE 'sk-svcacct-%')) THEN 'https://api.openai.com/v1'
        ELSE 'https://openrouter.ai/api/v1' END)::text AS base_url,
    CASE
      WHEN COALESCE(s.ai_provider,'') = 'gemini' OR
           (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%'))
      THEN 'gemini' ELSE 'openai' END::text AS format,
    v_limit AS daily_limit,
    COALESCE(v_used,0) AS daily_used
  FROM public.platform_settings s WHERE id = 1;
END;
$fn$;
REVOKE ALL ON FUNCTION public.get_ai_config_for_service(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_ai_config_for_service(uuid) TO service_role;

-- =========================================================
-- F2. Client RPC: raw key masked (UI compatibility preserved)
-- =========================================================
CREATE OR REPLACE FUNCTION public.get_ai_config_for_request()
RETURNS TABLE(enabled boolean, connected boolean, api_key text, model text, provider text,
              base_url text, format text, daily_limit integer, daily_used integer)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO public
AS $fn$
DECLARE
  v_uid uuid := auth.uid();
  v_role text;
  v_today date := current_date;
  v_limit integer := 20;
  v_used integer := 0;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'auth_required'; END IF;
  SELECT role INTO v_role FROM public.profiles WHERE id = v_uid;
  v_role := COALESCE(v_role,'student');
  IF v_role IN ('admin','superadmin') THEN v_limit := 9999;
  ELSIF v_role = 'instructor' THEN v_limit := 100;
  END IF;
  SELECT COALESCE(messages_used,0) INTO v_used FROM public.ai_daily_usage
    WHERE user_id = v_uid AND usage_date = v_today;
  RETURN QUERY SELECT
    (COALESCE((SELECT is_enabled FROM public.system_toggles WHERE key='ai_enabled'), false))::boolean AS enabled,
    COALESCE(s.ai_connected, false) AS connected,
    -- SECURITY FIX: the raw provider key never leaves the database.
    -- Clients only get a masked preview (non-empty so existing UI checks keep working).
    (CASE WHEN COALESCE(s.ai_api_key,'') = '' THEN ''
          ELSE COALESCE(NULLIF(s.ai_key_masked,''), 'configured-****') END)::text AS api_key,
    COALESCE(NULLIF(s.ai_model,''), 'gemini-2.0-flash')::text AS model,
    COALESCE(NULLIF(s.ai_provider,''),
      CASE
        WHEN s.ai_api_key LIKE 'sk-orca-%' THEN 'orcarouter'
        WHEN s.ai_api_key LIKE 'sk-or-v1-%' OR s.ai_api_key LIKE 'sk-or-v0-%' THEN 'openrouter'
        WHEN s.ai_api_key LIKE 'gsk_%' THEN 'groq'
        WHEN s.ai_api_key LIKE 'xai-%' OR s.ai_api_key LIKE 'xpl_%' OR s.ai_api_key LIKE 'grok_%' THEN 'xai'
        WHEN s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%' THEN 'gemini'
        WHEN s.ai_api_key LIKE 'fw_%' THEN 'fireworks'
        WHEN s.ai_api_key LIKE 'pplx-%' THEN 'perplexity'
        WHEN s.ai_api_key LIKE 'sk-ws-%' THEN 'alibaba'
        WHEN s.ai_api_key LIKE 'sk-proj-%' OR s.ai_api_key LIKE 'sk-svcacct-%' THEN 'openai'
        ELSE 'openrouter' END)::text AS provider,
    COALESCE(NULLIF(s.ai_base_url,''),
      CASE
        WHEN s.ai_provider = 'orcarouter' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'sk-orca-%') THEN 'https://api.orcarouter.ai/v1'
        WHEN s.ai_provider = 'openrouter' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'sk-or-v1-%' OR s.ai_api_key LIKE 'sk-or-v0-%')) THEN 'https://openrouter.ai/api/v1'
        WHEN s.ai_provider = 'groq' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'gsk_%') THEN 'https://api.groq.com/openai/v1'
        WHEN s.ai_provider = 'gemini' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%')) THEN 'https://generativelanguage.googleapis.com/v1beta'
        WHEN s.ai_provider = 'xai' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'xai-%' OR s.ai_api_key LIKE 'xpl_%' OR s.ai_api_key LIKE 'grok_%')) THEN 'https://api.x.ai/v1'
        WHEN s.ai_provider = 'fireworks' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'fw_%') THEN 'https://api.fireworks.ai/inference/v1'
        WHEN s.ai_provider = 'perplexity' OR (s.ai_provider IS NULL AND s.ai_api_key LIKE 'pplx-%') THEN 'https://api.perplexity.ai'
        WHEN s.ai_provider = 'deepseek' THEN 'https://api.deepseek.com/v1'
        WHEN s.ai_provider = 'together' THEN 'https://api.together.xyz/v1'
        WHEN s.ai_provider = 'alibaba' THEN 'https://dashscope.aliyuncs.com/compatible-mode/v1'
        WHEN s.ai_provider = 'openai' OR (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'sk-proj-%' OR s.ai_api_key LIKE 'sk-svcacct-%')) THEN 'https://api.openai.com/v1'
        ELSE 'https://openrouter.ai/api/v1' END)::text AS base_url,
    CASE
      WHEN COALESCE(s.ai_provider,'') = 'gemini' OR
           (s.ai_provider IS NULL AND (s.ai_api_key LIKE 'AIza%' OR s.ai_api_key LIKE 'AQ.%'))
      THEN 'gemini' ELSE 'openai' END::text AS format,
    v_limit AS daily_limit,
    COALESCE(v_used,0) AS daily_used
  FROM public.platform_settings s WHERE id = 1;
END;
$fn$;

-- =========================================================
-- F3. increment_ai_usage: single canonical, capped, self-scoped
-- =========================================================
DROP FUNCTION IF EXISTS public.increment_ai_usage(uuid, integer, text, numeric);
DROP FUNCTION IF EXISTS public.increment_ai_usage(uuid, text, integer, numeric);

CREATE OR REPLACE FUNCTION public.increment_ai_usage(p_uid uuid, p_model text DEFAULT '', p_tokens integer DEFAULT 0, p_cost numeric DEFAULT 0)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public
AS $fn$
DECLARE
  v_uid uuid := coalesce(auth.uid(), p_uid); -- users can only count for themselves; service role passes p_uid
  today date := (now() AT TIME ZONE 'UTC')::date;
  v_role text;
  v_cap integer := 20;
  v_used integer := 0;
BEGIN
  IF v_uid IS NULL THEN RETURN false; END IF;
  SELECT role INTO v_role FROM public.profiles WHERE id = v_uid;
  v_role := COALESCE(v_role,'student');
  IF v_role IN ('admin','superadmin') THEN v_cap := 9999;
  ELSIF v_role = 'instructor' THEN v_cap := 100;
  END IF;
  SELECT COALESCE(messages_used,0) INTO v_used FROM public.ai_daily_usage
    WHERE user_id = v_uid AND usage_date = today;
  IF v_cap > 0 AND COALESCE(v_used,0) >= v_cap THEN
    RETURN false; -- limit reached; nothing counted
  END IF;
  INSERT INTO public.ai_daily_usage (user_id, usage_date, messages_used, total_tokens)
  VALUES (v_uid, today, 1, GREATEST(p_tokens, 0))
  ON CONFLICT (user_id, usage_date)
  DO UPDATE SET messages_used = public.ai_daily_usage.messages_used + 1,
                total_tokens = public.ai_daily_usage.total_tokens + GREATEST(p_tokens, 0);
  UPDATE public.ai_subscriptions
     SET messages_used_this_period = messages_used_this_period + 1,
         updated_at = now()
   WHERE user_id = v_uid AND status = 'active'
     AND (expires_at IS NULL OR expires_at > now());
  INSERT INTO public.ai_usage_log (user_id, model, total_tokens, estimated_cost_usd, success, requested_date)
  VALUES (v_uid, COALESCE(p_model, ''), GREATEST(p_tokens, 0), COALESCE(p_cost, 0), true, today);
  RETURN true;
END;
$fn$;
REVOKE ALL ON FUNCTION public.increment_ai_usage(uuid, text, integer, numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.increment_ai_usage(uuid, text, integer, numeric) TO service_role;

-- =========================================================
-- F4. get_ai_entitlement: self-scoped (users cannot peek at others)
-- =========================================================
CREATE OR REPLACE FUNCTION public.get_ai_entitlement(p_uid uuid)
RETURNS TABLE(plan_id uuid, plan_slug text, tier integer, daily_cap integer, monthly_limit integer,
              daily_used integer, monthly_used integer, can_send boolean, ai_enabled boolean, ai_connected boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public'
AS $function$
  WITH v AS (SELECT coalesce(auth.uid(), p_uid) AS eff_uid),
    toggles AS (
      SELECT COALESCE(bool_or(CASE WHEN key = 'ai_enabled' THEN is_enabled ELSE false END), false) AS ai_on
      FROM public.system_toggles WHERE key = 'ai_enabled'
    ),
    conn AS (SELECT ai_connected AS ok FROM public.platform_settings WHERE id = 1),
    settings AS (SELECT COALESCE(ai_daily_free_messages, 10) AS free_daily FROM public.platform_settings WHERE id = 1),
    active_sub AS (
      SELECT s.plan_id, p.slug AS plan_slug, p.tier, p.daily_cap, p.monthly_messages,
             s.messages_used_this_period AS month_used
      FROM public.ai_subscriptions s
      JOIN public.ai_subscription_plans p ON p.id = s.plan_id, v
      WHERE s.user_id = v.eff_uid AND s.status = 'active'
        AND (s.expires_at IS NULL OR s.expires_at > now())
      ORDER BY p.tier DESC LIMIT 1
    ),
    daily AS (
      SELECT COALESCE(messages_used, 0) AS used
      FROM public.ai_daily_usage, v
      WHERE ai_daily_usage.user_id = v.eff_uid
        AND usage_date = (now() AT TIME ZONE 'UTC')::date
    )
  SELECT
    a.plan_id,
    COALESCE(a.plan_slug, 'free') AS plan_slug,
    COALESCE(a.tier, 0) AS tier,
    CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily)
         ELSE s.free_daily END AS daily_cap,
    COALESCE(a.monthly_messages, 0) AS monthly_limit,
    COALESCE(d.used, 0) AS daily_used,
    COALESCE(a.month_used, 0) AS monthly_used,
    (t.ai_on AND c.ok AND (
      (CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily) ELSE s.free_daily END <= 0)
      OR (COALESCE(d.used, 0) < CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily) ELSE s.free_daily END)
    )) AS can_send,
    COALESCE(t.ai_on, false) AS ai_enabled,
    COALESCE(c.ok, false) AS ai_connected
  FROM toggles t, conn c, settings s, v
  LEFT JOIN active_sub a ON true
  LEFT JOIN daily d ON true;
$function$;

-- =========================================================
-- F5. Users may no longer write their own quota counter
-- =========================================================
DROP POLICY IF EXISTS ai_daily_own_all ON public.ai_daily_usage;

-- =========================================================
-- F6. Library purchases: pending-only requests at exact price
-- =========================================================
DROP POLICY IF EXISTS library_purchases_insert ON public.library_purchases;
CREATE POLICY library_purchases_insert ON public.library_purchases
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id = (select auth.uid())
    AND status = 'pending'
    AND amount = (select price from public.library_items i where i.id = item_id)
  );

-- =========================================================
-- F7+F8. platform_settings grants rebuilt (column-level reads)
-- =========================================================
REVOKE ALL ON public.platform_settings FROM anon;
REVOKE ALL ON public.platform_settings FROM authenticated;
GRANT SELECT (id, default_academy_commission_rate, agreement_title, agreement_terms, updated_at,
  academy_name, academy_tagline, contact_email, contact_phone, support_whatsapp, logo_url, about_text,
  live_provider, live_join_url_template, ai_provider, ai_model, ai_base_url, ai_temperature,
  ai_max_tokens, ai_daily_free_messages, ai_system_prompt, ai_connected, ai_last_test_at,
  ai_key_masked, ai_last_error, support_email, banned_message)
  ON public.platform_settings TO anon, authenticated;
REVOKE ALL (ai_api_key) ON public.platform_settings FROM anon, authenticated;
GRANT UPDATE (ai_api_key) ON public.platform_settings TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.platform_settings TO authenticated;
