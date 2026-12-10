-- RPCs for approving/rejecting AI subscription payment orders
-- SECURITY DEFINER so admins can update orders and activate subscriptions
-- in a single atomic action.

CREATE OR REPLACE FUNCTION public.approve_ai_subscription_order(p_order_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid;
  v_meta jsonb;
  v_days integer := 30;
  v_plan text;
  v_role text;
BEGIN
  -- Admin-only check
  SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
  IF v_role IS NULL OR v_role NOT IN ('admin','super_admin','staff') THEN
    RAISE EXCEPTION 'غير مصرح: فقط المشرفون من يمكنهم الاعتماد';
  END IF;

  SELECT user_id, metadata INTO v_uid, v_meta
  FROM public.payment_orders
  WHERE id = p_order_id AND order_type = 'ai_subscription' AND status IN ('pending','under_review');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'الطلب غير موجود أو تمت مراجعته مسبقاً';
  END IF;

  -- Mark order paid
  UPDATE public.payment_orders
  SET status = 'paid',
      reviewed_by = auth.uid(),
      reviewed_at = now()
  WHERE id = p_order_id;

  -- Duration from metadata (plan_days) or default 30
  v_days := COALESCE((v_meta->>'plan_days')::int, 30);
  v_plan := COALESCE(v_meta->>'plan_key', v_meta->>'plan_slug', 'basic');

  -- Upsert subscription: extend existing if active
  INSERT INTO public.ai_subscriptions(user_id, status, plan_type, started_at, expires_at, source_order_id)
  VALUES (v_uid, 'active', v_plan, now(), now() + (v_days || ' days')::interval, p_order_id)
  ON CONFLICT (user_id) DO UPDATE
    SET status = 'active',
        plan_type = EXCLUDED.plan_type,
        started_at = CASE
          WHEN public.ai_subscriptions.expires_at < now() THEN now()
          ELSE public.ai_subscriptions.started_at
        END,
        expires_at = CASE
          WHEN public.ai_subscriptions.expires_at < now() THEN now() + (v_days || ' days')::interval
          ELSE public.ai_subscriptions.expires_at + (v_days || ' days')::interval
        END,
        source_order_id = EXCLUDED.source_order_id,
        updated_at = now();

  RETURN true;
END;
$$;

CREATE OR REPLACE FUNCTION public.reject_payment_order(p_order_id uuid, p_reason text DEFAULT '')
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text;
BEGIN
  SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
  IF v_role IS NULL OR v_role NOT IN ('admin','super_admin','staff') THEN
    RAISE EXCEPTION 'غير مصرح: فقط المشرفون من يمكنهم الرفض';
  END IF;

  UPDATE public.payment_orders
  SET status = 'rejected',
      reviewed_by = auth.uid(),
      reviewed_at = now(),
      rejection_reason = p_reason
  WHERE id = p_order_id AND status IN ('pending','under_review');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'الطلب غير موجود أو تمت مراجعته مسبقاً';
  END IF;

  RETURN true;
END;
$$;

-- Grant execute to authenticated users (RLS will restrict via admin check inside function if needed)
GRANT EXECUTE ON FUNCTION public.approve_ai_subscription_order(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_payment_order(uuid, text) TO authenticated;
