-- Fix get_ai_entitlement: previously used GREATEST(plan_cap, free_daily) which
-- could show wrong cap (e.g. free_daily higher than a paid plan). Now: paid
-- subscribers see their exact plan cap; free users see platform free_daily.
CREATE OR REPLACE FUNCTION public.get_ai_entitlement(p_uid uuid)
RETURNS TABLE(plan_id uuid, plan_slug text, tier integer, daily_cap integer, monthly_limit integer, daily_used integer, monthly_used integer, can_send boolean, ai_enabled boolean, ai_connected boolean)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  WITH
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
      JOIN public.ai_subscription_plans p ON p.id = s.plan_id
      WHERE s.user_id = p_uid AND s.status = 'active'
        AND (s.expires_at IS NULL OR s.expires_at > now())
      ORDER BY p.tier DESC LIMIT 1
    ),
    daily AS (
      SELECT COALESCE(messages_used, 0) AS used
      FROM public.ai_daily_usage
      WHERE user_id = p_uid AND usage_date = (now() AT TIME ZONE 'UTC')::date
    )
  SELECT
    a.plan_id,
    COALESCE(a.plan_slug, 'free') AS plan_slug,
    COALESCE(a.tier, 0) AS tier,
    CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily) ELSE s.free_daily END AS daily_cap,
    COALESCE(a.monthly_messages, 0) AS monthly_limit,
    COALESCE(d.used, 0) AS daily_used,
    COALESCE(a.month_used, 0) AS monthly_used,
    (t.ai_on AND c.ok AND (
      (CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily) ELSE s.free_daily END <= 0)
      OR (COALESCE(d.used, 0) < CASE WHEN a.plan_id IS NOT NULL THEN COALESCE(a.daily_cap, s.free_daily) ELSE s.free_daily END)
    )) AS can_send,
    COALESCE(t.ai_on, false) AS ai_enabled,
    COALESCE(c.ok, false) AS ai_connected
  FROM toggles t, conn c, settings s
  LEFT JOIN active_sub a ON true
  LEFT JOIN daily d ON true;
$function$;

GRANT EXECUTE ON FUNCTION public.get_ai_entitlement(uuid) TO authenticated;
