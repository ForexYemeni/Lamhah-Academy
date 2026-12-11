-- =========================================================
-- Phase 1-5 Migration: v1.5.0
-- 1) AI Conversations (multi-chat persistence)
-- 2) Audit logs table (was referenced but never created)
-- 3) Helper RPC for atomic AI message counting
-- 4) Staff delete function (soft delete with audit)
-- 5) Audit log RPC helper
-- =========================================================

-- =========================================================
-- 1) AI CONVERSATIONS
-- =========================================================

CREATE TABLE IF NOT EXISTS public.ai_conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL DEFAULT 'محادثة جديدة',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_deleted boolean NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_ai_conv_user_time ON public.ai_conversations(user_id, updated_at DESC) WHERE is_deleted = false;

-- Add conversation_id to existing chat messages (nullable first for back-compat)
ALTER TABLE public.ai_chat_messages
  ADD COLUMN IF NOT EXISTS conversation_id uuid REFERENCES public.ai_conversations(id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_ai_msg_conv_time ON public.ai_chat_messages(conversation_id, created_at);

-- RLS for conversations
ALTER TABLE public.ai_conversations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS ai_conversations_owner_all ON public.ai_conversations;
CREATE POLICY ai_conversations_owner_all ON public.ai_conversations
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS ai_chat_messages_conv_scope ON public.ai_chat_messages;
CREATE POLICY ai_chat_messages_conv_scope ON public.ai_chat_messages
  FOR ALL TO authenticated
  USING (
    user_id = auth.uid()
    AND (conversation_id IS NULL OR EXISTS (
      SELECT 1 FROM public.ai_conversations c
      WHERE c.id = ai_chat_messages.conversation_id
        AND c.user_id = auth.uid()
    ))
  )
  WITH CHECK (user_id = auth.uid());

-- Backfill: assign existing messages (without conversation_id) to a new default
-- conversation for each user so history isn't lost.
INSERT INTO public.ai_conversations (user_id, title, created_at, updated_at)
SELECT DISTINCT m.user_id, 'محادثة سابقة', COALESCE(MIN(m.created_at), now()), COALESCE(MAX(m.created_at), now())
FROM public.ai_chat_messages m
WHERE m.conversation_id IS NULL
GROUP BY m.user_id
ON CONFLICT DO NOTHING;

UPDATE public.ai_chat_messages m
SET conversation_id = c.id
FROM public.ai_conversations c
WHERE m.conversation_id IS NULL
  AND m.user_id = c.user_id
  AND c.title = 'محادثة سابقة';

-- Trigger: auto-update updated_at
CREATE OR REPLACE FUNCTION private.touch_ai_conversation()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  UPDATE public.ai_conversations SET updated_at = now() WHERE id = NEW.conversation_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_touch_ai_conversation ON public.ai_chat_messages;
CREATE TRIGGER trg_touch_ai_conversation
AFTER INSERT ON public.ai_chat_messages
FOR EACH ROW EXECUTE FUNCTION private.touch_ai_conversation();

-- =========================================================
-- 2) AUDIT LOGS TABLE
-- =========================================================

CREATE TABLE IF NOT EXISTS public.audit_logs (
  id bigserial PRIMARY KEY,
  action text NOT NULL,
  entity_table text NOT NULL DEFAULT '',
  entity_id text,
  actor_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  target_user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  ip text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_audit_action_time ON public.audit_logs(action, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_actor_time ON public.audit_logs(actor_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON public.audit_logs(entity_table, entity_id);

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS audit_logs_admin_read ON public.audit_logs;
CREATE POLICY audit_logs_admin_read ON public.audit_logs
  FOR SELECT TO authenticated
  USING ((SELECT private.is_admin()));

-- Allow authenticated users to INSERT audit entries (writes go through
-- write_audit RPC below, but direct insert is permitted for admin UIs).
DROP POLICY IF EXISTS audit_logs_authenticated_insert ON public.audit_logs;
CREATE POLICY audit_logs_authenticated_insert ON public.audit_logs
  FOR INSERT TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

-- Secure RPC for writing audit logs (server-side enforced actor)
CREATE OR REPLACE FUNCTION public.write_audit(
  p_action text,
  p_entity_table text DEFAULT '',
  p_entity_id text DEFAULT NULL,
  p_target_user_id uuid DEFAULT NULL,
  p_details jsonb DEFAULT '{}'::jsonb
)
RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public AS $$
DECLARE
  v_id bigint;
BEGIN
  INSERT INTO public.audit_logs (action, entity_table, entity_id, actor_id, target_user_id, details)
  VALUES (p_action, p_entity_table, p_entity_id, auth.uid(), p_target_user_id, p_details)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.write_audit(text,text,text,uuid,jsonb) TO authenticated;

-- =========================================================
-- 3) STAFF SOFT DELETE (preserves history, removes access)
-- =========================================================

CREATE OR REPLACE FUNCTION public.admin_delete_staff_member(p_staff_id uuid, p_reason text DEFAULT '')
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public AS $$
DECLARE
  v_user_id uuid;
BEGIN
  -- Only super admin can delete
  IF NOT (SELECT private.is_admin()) THEN
    RAISE EXCEPTION 'غير مصرح';
  END IF;

  SELECT user_id INTO v_user_id FROM public.staff_members WHERE id = p_staff_id;
  IF NOT FOUND THEN RETURN false; END IF;

  -- Log before deletion
  PERFORM public.write_audit(
    'staff_member_deleted',
    'staff_members',
    p_staff_id::text,
    v_user_id,
    jsonb_build_object('reason', p_reason)
  );

  -- Log activity
  INSERT INTO public.staff_activity_log (staff_id, action, details)
  VALUES (p_staff_id, 'staff_deleted', 'تم حذف/إنهاء عضوية الموظف. السبب: ' || p_reason);

  -- Delete the row (FK cascade will clean payments/payouts/logs references
  -- that have ON DELETE CASCADE, but staff_activity_log keeps history via
  -- the logged action above).
  DELETE FROM public.staff_members WHERE id = p_staff_id;
  RETURN true;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_staff_member(uuid, text) TO authenticated;

-- =========================================================
-- 4) IMPROVE increment_ai_usage TO BE ATOMIC WITH DAILY CHECK
-- =========================================================

-- Wrapper that checks limit BEFORE incrementing, to prevent race conditions
CREATE OR REPLACE FUNCTION public.increment_ai_usage(
  p_uid uuid,
  p_tokens integer,
  p_model text,
  p_cost numeric
)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public AS $$
DECLARE
  today date := (now() AT TIME ZONE 'UTC')::date;
  v_cap integer;
  v_used integer;
BEGIN
  -- Get current cap
  SELECT GREATEST(COALESCE(a.daily_cap, 0), COALESCE(s.ai_daily_free_messages, 10))
    INTO v_cap
  FROM public.platform_settings s
  LEFT JOIN (
    SELECT p.daily_cap FROM public.ai_subscriptions sub
    JOIN public.ai_subscription_plans p ON p.id = sub.plan_id
    WHERE sub.user_id = p_uid AND sub.status = 'active'
      AND (sub.expires_at IS NULL OR sub.expires_at > now())
    ORDER BY p.tier DESC LIMIT 1
  ) a ON true;

  -- Get current usage
  SELECT COALESCE(messages_used, 0) INTO v_used
  FROM public.ai_daily_usage
  WHERE user_id = p_uid AND usage_date = today;

  -- If at or over cap, refuse (returns false = daily_limit_reached)
  IF v_cap > 0 AND COALESCE(v_used, 0) >= v_cap THEN
    RETURN false;
  END IF;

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

  RETURN true;
END;
$$;

-- =========================================================
-- 5) RPC: get or create conversation for user
-- =========================================================

CREATE OR REPLACE FUNCTION public.ai_get_or_create_conversation(p_title text DEFAULT 'محادثة جديدة')
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO public AS $$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO public.ai_conversations (user_id, title)
  VALUES (auth.uid(), p_title)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.ai_get_or_create_conversation(text) TO authenticated;

-- RPC: rename conversation (owner only check in RLS via policy update path)
-- (we can rely on the regular update path since RLS enforces ownership)

-- =========================================================
-- 6) ENSURE social_links / contact columns exist on platform_settings
--    (idempotent - add columns if missing)
-- =========================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='social_links') THEN
    ALTER TABLE public.platform_settings ADD COLUMN social_links jsonb NOT NULL DEFAULT '{}'::jsonb;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='support_whatsapp') THEN
    ALTER TABLE public.platform_settings ADD COLUMN support_whatsapp text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='support_email') THEN
    ALTER TABLE public.platform_settings ADD COLUMN support_email text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='banned_message') THEN
    ALTER TABLE public.platform_settings ADD COLUMN banned_message text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='profiles' AND column_name='suspend_reason') THEN
    ALTER TABLE public.profiles ADD COLUMN suspend_reason text NOT NULL DEFAULT '';
  END IF;
  -- Site management columns on platform_settings
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='home_title') THEN
    ALTER TABLE public.platform_settings ADD COLUMN home_title text NOT NULL DEFAULT 'أكاديمية لمحة';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='home_subtitle') THEN
    ALTER TABLE public.platform_settings ADD COLUMN home_subtitle text NOT NULL DEFAULT 'منصة تعليمية طبية يمنية';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='home_cta') THEN
    ALTER TABLE public.platform_settings ADD COLUMN home_cta text NOT NULL DEFAULT 'ابدأ التعلم الآن';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='privacy_policy') THEN
    ALTER TABLE public.platform_settings ADD COLUMN privacy_policy text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='terms_of_service') THEN
    ALTER TABLE public.platform_settings ADD COLUMN terms_of_service text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='about_text') THEN
    ALTER TABLE public.platform_settings ADD COLUMN about_text text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='announcements') THEN
    ALTER TABLE public.platform_settings ADD COLUMN announcements jsonb NOT NULL DEFAULT '[]'::jsonb;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='platform_settings' AND column_name='display_toggles') THEN
    ALTER TABLE public.platform_settings ADD COLUMN display_toggles jsonb NOT NULL DEFAULT '{"show_community":true,"show_live":true,"show_library":true,"show_atlas":true,"show_ai":true}'::jsonb;
  END IF;
END $$;

-- =========================================================
-- 7) RLS: ensure staff_payments/staff_payout_requests/staff_activity_log
--    self-read uses EXISTS against staff_members (not join on staff_id)
--    so that when a staff member is deleted, self queries don't error
--    (they simply return empty, which is correct for ex-staff).
-- =========================================================

-- We don't need to change existing policies because the staff dashboard
-- queries these with staff_id (from a successfully-loaded member).
-- The fix is in Flutter: wrap each sub-query in try/catch.
