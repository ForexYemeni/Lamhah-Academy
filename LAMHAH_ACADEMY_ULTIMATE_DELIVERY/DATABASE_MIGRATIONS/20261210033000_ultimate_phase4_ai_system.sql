-- =====================================================================
-- Lamhah Academy — ULTIMATE PHASE 4: LAMHAH AI
-- Server-side API key (stored in Supabase secrets, NEVER in DB/Flutter).
-- Usage counters + monthly subscription plans + subscriptions + logs.
-- System toggle 'ai_enabled' and 'ai_subscriptions_enabled' seeded
-- in phase 1 (default OFF); AI can only be enabled after a successful
-- connection test (admin page enforces this UI-side, Edge Function
-- enforces it server-side).
-- =====================================================================

-- =========================================================
-- 1) AI SETTINGS
-- Provider/model/default-limits are stored in DB (non-secret).
-- The actual API KEY is stored ONLY as a Supabase secret
-- (AI_API_KEY), never in DB or in Flutter. The DB only holds
-- a masked preview + connection status flag.
-- =========================================================

ALTER TABLE public.platform_settings
  ADD COLUMN IF NOT EXISTS ai_provider text NOT NULL DEFAULT 'openai',
  ADD COLUMN IF NOT EXISTS ai_model text NOT NULL DEFAULT 'gpt-4o-mini',
  ADD COLUMN IF NOT EXISTS ai_base_url text NOT NULL DEFAULT 'https://api.openai.com/v1',
  ADD COLUMN IF NOT EXISTS ai_temperature numeric(3,2) NOT NULL DEFAULT 0.3,
  ADD COLUMN IF NOT EXISTS ai_max_tokens integer NOT NULL DEFAULT 800,
  ADD COLUMN IF NOT EXISTS ai_daily_free_messages integer NOT NULL DEFAULT 10,
  ADD COLUMN IF NOT EXISTS ai_system_prompt text NOT NULL DEFAULT 'أنت مساعد لمحة الذكي التعليمي في أكاديمية لمحة الطبية. أجب بأسلوب تعليمي واضح باللغة العربية، واستشهد بالمصادر عند الحاجة، ولا تختلق معلومات طبية غير مؤكدة.',
  ADD COLUMN IF NOT EXISTS ai_connected boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS ai_last_test_at timestamptz,
  ADD COLUMN IF NOT EXISTS ai_key_masked text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS ai_last_error text NOT NULL DEFAULT '';

-- =========================================================
-- 2) USAGE LOG + DAILY COUNTERS
-- Every AI call is logged server-side (Edge Function) with:
-- user, model, tokens used, cost (if available), timestamp.
-- We also keep a per-user daily counter to enforce free limits.
-- =========================================================

CREATE TABLE IF NOT EXISTS public.ai_usage_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  provider text NOT NULL DEFAULT 'openai',
  model text NOT NULL DEFAULT '',
  messages_in integer NOT NULL DEFAULT 0,
  prompt_tokens integer NOT NULL DEFAULT 0,
  completion_tokens integer NOT NULL DEFAULT 0,
  total_tokens integer NOT NULL DEFAULT 0,
  estimated_cost_usd numeric(14,6) NOT NULL DEFAULT 0,
  success boolean NOT NULL DEFAULT true,
  error_message text NOT NULL DEFAULT '',
  requested_at timestamptz NOT NULL DEFAULT now(),
  requested_date date NOT NULL DEFAULT (now() AT TIME ZONE 'UTC')::date
);

CREATE INDEX IF NOT EXISTS idx_ai_usage_user_date ON public.ai_usage_log(user_id, requested_date);
CREATE INDEX IF NOT EXISTS idx_ai_usage_date ON public.ai_usage_log(requested_date DESC);

CREATE TABLE IF NOT EXISTS public.ai_daily_usage (
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  usage_date date NOT NULL DEFAULT (now() AT TIME ZONE 'UTC')::date,
  messages_used integer NOT NULL DEFAULT 0,
  total_tokens integer NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, usage_date)
);

-- =========================================================
-- 3) SUBSCRIPTION PLANS + ACTIVE SUBSCRIPTIONS
-- Prices/limits fully editable from admin. Payments go through
-- the existing payment_orders system (linked via payment_order_id).
-- =========================================================

CREATE TABLE IF NOT EXISTS public.ai_subscription_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  name_ar text NOT NULL,
  name_en text,
  description text NOT NULL DEFAULT '',
  tier integer NOT NULL DEFAULT 0, -- 0=free, 1=basic, 2=pro, 3=premium
  monthly_messages integer NOT NULL DEFAULT 0, -- 0 = unlimited within provider cap
  daily_cap integer NOT NULL DEFAULT 0,
  allowed_models jsonb NOT NULL DEFAULT '["gpt-4o-mini"]'::jsonb,
  price_usd numeric(14,2) NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'USD',
  is_active boolean NOT NULL DEFAULT true,
  is_default boolean NOT NULL DEFAULT false,
  features jsonb NOT NULL DEFAULT '[]'::jsonb,
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.ai_subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  plan_id uuid NOT NULL REFERENCES public.ai_subscription_plans(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'active'
    CHECK (status IN ('active','cancelled','expired','pending_payment')),
  starts_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  payment_order_id uuid REFERENCES public.payment_orders(id) ON DELETE SET NULL,
  messages_used_this_period integer NOT NULL DEFAULT 0,
  cancelled_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ai_subs_user_active ON public.ai_subscriptions(user_id, status);

-- =========================================================
-- 4) CHAT HISTORY (for user's assistant)
-- =========================================================

CREATE TABLE IF NOT EXISTS public.ai_chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('user','assistant','system')),
  content text NOT NULL,
  model text NOT NULL DEFAULT '',
  tokens integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ai_chat_user_time ON public.ai_chat_messages(user_id, created_at DESC);

-- =========================================================
-- 5) SEED: Default free plan
-- =========================================================

INSERT INTO public.ai_subscription_plans (slug, name_ar, name_en, description, tier, monthly_messages, daily_cap, allowed_models, price_usd, is_active, is_default, features, sort_order) VALUES
  ('free', 'الباقة المجانية', 'Free', 'عدد محدود من الرسائل يومياً للاستكشاف والتجربة', 0, 0, 10, '["gpt-4o-mini"]'::jsonb, 0, true, true, '["10 رسائل يومياً","نموذج أساسي","إجابات تعليمية عامة"]'::jsonb, 0)
ON CONFLICT (slug) DO NOTHING;

-- =========================================================
-- 6) HELPER: Get user's current AI entitlement (plan + remaining)
-- Returns tier / plan_id / daily_used / daily_limit / monthly_used / monthly_limit
-- Edge Function uses this before every call.
-- =========================================================

CREATE OR REPLACE FUNCTION public.get_ai_entitlement(p_uid uuid)
RETURNS TABLE(
  plan_id uuid,
  plan_slug text,
  tier integer,
  daily_cap integer,
  monthly_limit integer,
  daily_used integer,
  monthly_used integer,
  can_send boolean,
  ai_enabled boolean,
  ai_connected boolean
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO public AS $$
  WITH
    toggles AS (
      SELECT
        bool_or(CASE WHEN key = 'ai_enabled' THEN is_enabled ELSE false END) AS ai_on,
        bool_or(CASE WHEN key = 'ai_enabled' AND is_enabled THEN
          EXISTS (SELECT 1 FROM public.platform_settings WHERE id = 1 AND ai_connected = true)
        ELSE false END) AS conn_ok
      FROM public.system_toggles
      WHERE key IN ('ai_enabled')
    ),
    settings AS (
      SELECT ai_daily_free_messages AS free_daily FROM public.platform_settings WHERE id = 1
    ),
    active_sub AS (
      SELECT s.plan_id, p.slug AS plan_slug, p.tier, p.daily_cap, p.monthly_messages,
             s.messages_used_this_period AS month_used
      FROM public.ai_subscriptions s
      JOIN public.ai_subscription_plans p ON p.id = s.plan_id
      WHERE s.user_id = p_uid AND s.status = 'active'
        AND (s.expires_at IS NULL OR s.expires_at > now())
      ORDER BY p.tier DESC
      LIMIT 1
    ),
    daily AS (
      SELECT COALESCE(messages_used, 0) AS used
      FROM public.ai_daily_usage
      WHERE user_id = p_uid AND usage_date = (now() AT TIME ZONE 'UTC')::date
    )
  SELECT
    COALESCE(a.plan_id, NULL) AS plan_id,
    COALESCE(a.plan_slug, 'free') AS plan_slug,
    COALESCE(a.tier, 0) AS tier,
    GREATEST(COALESCE(a.daily_cap, 0), COALESCE(s.free_daily, 10)) AS daily_cap,
    COALESCE(a.monthly_messages, 0) AS monthly_limit,
    COALESCE(d.used, 0) AS daily_used,
    COALESCE(a.month_used, 0) AS monthly_used,
    (t.ai_on AND (
      (COALESCE(a.daily_cap, s.free_daily, 10) <= 0)
      OR (COALESCE(d.used, 0) < GREATEST(COALESCE(a.daily_cap, 0), COALESCE(s.free_daily, 10)))
    )) AS can_send,
    COALESCE(t.ai_on, false) AS ai_enabled,
    COALESCE(t.conn_ok, false) AS ai_connected
  FROM toggles t CROSS JOIN settings s
  LEFT JOIN active_sub a ON true
  LEFT JOIN daily d ON true;
$$;

-- =========================================================
-- 7) INCREMENT USAGE (called by Edge Function after successful call)
-- =========================================================

CREATE OR REPLACE FUNCTION public.increment_ai_usage(
  p_uid uuid,
  p_tokens integer,
  p_model text,
  p_cost numeric
)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public AS $$
DECLARE
  today date := (now() AT TIME ZONE 'UTC')::date;
BEGIN
  INSERT INTO public.ai_daily_usage (user_id, usage_date, messages_used, total_tokens)
  VALUES (p_uid, today, 1, GREATEST(p_tokens, 0))
  ON CONFLICT (user_id, usage_date)
  DO UPDATE SET messages_used = public.ai_daily_usage.messages_used + 1,
                total_tokens = public.ai_daily_usage.total_tokens + GREATEST(p_tokens, 0);

  UPDATE public.ai_subscriptions
     SET messages_used_this_period = messages_used_this_period + 1,
         updated_at = now()
   WHERE user_id = p_uid AND status = 'active'
     AND (expires_at IS NULL OR expires_at > now());

  INSERT INTO public.ai_usage_log (user_id, model, total_tokens, estimated_cost_usd, success, requested_date)
  VALUES (p_uid, COALESCE(p_model, ''), GREATEST(p_tokens, 0), COALESCE(p_cost, 0), true, today);
END;
$$;

-- =========================================================
-- 8) RLS
-- =========================================================

ALTER TABLE public.ai_usage_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_daily_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;

-- Plans: everyone can read active plans
CREATE POLICY ai_plans_read_active ON public.ai_subscription_plans FOR SELECT USING (is_active = true);
CREATE POLICY ai_plans_admin ON public.ai_subscription_plans FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

-- Usage: user sees own; admin sees all; Edge Functions use service role
CREATE POLICY ai_usage_own ON public.ai_usage_log FOR SELECT USING (user_id = auth.uid());
CREATE POLICY ai_usage_admin ON public.ai_usage_log FOR SELECT USING (private.is_admin());

CREATE POLICY ai_daily_own ON public.ai_daily_usage FOR SELECT USING (user_id = auth.uid());
CREATE POLICY ai_daily_admin ON public.ai_daily_usage FOR SELECT USING (private.is_admin());

-- Subscriptions: user sees own, admin sees all; only admin can update status
CREATE POLICY ai_subs_own ON public.ai_subscriptions FOR SELECT USING (user_id = auth.uid());
CREATE POLICY ai_subs_admin_all ON public.ai_subscriptions FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());
CREATE POLICY ai_subs_insert_own ON public.ai_subscriptions FOR INSERT WITH CHECK (user_id = auth.uid());

-- Chat messages: user owns theirs
CREATE POLICY ai_chat_own ON public.ai_chat_messages FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY ai_chat_admin ON public.ai_chat_messages FOR SELECT USING (private.is_admin());

-- platform_settings already has admin RLS from previous phases.
-- Edge Functions (service_role) can write usage; grants below.

-- =========================================================
-- 9) GRANTS
-- =========================================================

GRANT SELECT ON public.ai_subscription_plans TO anon, authenticated;
GRANT SELECT, INSERT ON public.ai_subscriptions TO authenticated;
GRANT SELECT ON public.ai_daily_usage, public.ai_usage_log, public.ai_chat_messages TO authenticated;
GRANT INSERT ON public.ai_chat_messages TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_ai_entitlement(uuid) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.increment_ai_usage(uuid, integer, text, numeric) TO authenticated, service_role;
GRANT ALL ON public.ai_subscription_plans, public.ai_subscriptions, public.ai_usage_log,
  public.ai_daily_usage, public.ai_chat_messages TO service_role;

DROP TRIGGER IF EXISTS trg_ai_plans_updated ON public.ai_subscription_plans;
CREATE TRIGGER trg_ai_plans_updated BEFORE UPDATE ON public.ai_subscription_plans
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS trg_ai_subs_updated ON public.ai_subscriptions;
CREATE TRIGGER trg_ai_subs_updated BEFORE UPDATE ON public.ai_subscriptions
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
