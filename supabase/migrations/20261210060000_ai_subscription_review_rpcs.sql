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
  v_slug text;
  v_plan_id uuid;
  v_role text;
  v_existing_id uuid;
  v_existing_expires timestamptz;
BEGIN
  -- Admin-only
  SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
  IF v_role IS NULL OR v_role NOT IN ('admin','super_admin','staff') THEN
    RAISE EXCEPTION 'Not authorized';
  END IF;

  SELECT user_id, metadata INTO v_uid, v_meta
  FROM public.payment_orders
  WHERE id = p_order_id AND order_type = 'ai_subscription' AND status IN ('pending','under_review');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found or already reviewed';
  END IF;

  v_slug := COALESCE(v_meta->>'plan_key', v_meta->>'plan_slug', 'basic');
  SELECT id INTO v_plan_id FROM public.ai_subscription_plans WHERE slug = v_slug AND is_active = true LIMIT 1;
  IF v_plan_id IS NULL THEN
    SELECT id INTO v_plan_id FROM public.ai_subscription_plans WHERE is_default = true LIMIT 1;
  END IF;

  UPDATE public.payment_orders
  SET status = 'paid',
      reviewed_by = auth.uid(),
      reviewed_at = now()
  WHERE id = p_order_id;

  -- Extend existing active subscription or create new
  SELECT id, expires_at INTO v_existing_id, v_existing_expires
  FROM public.ai_subscriptions
  WHERE user_id = v_uid AND status = 'active'
  ORDER BY expires_at DESC NULLS LAST
  LIMIT 1;

  IF v_existing_id IS NOT NULL THEN
    UPDATE public.ai_subscriptions
    SET plan_id = v_plan_id,
        expires_at = CASE WHEN expires_at IS NULL OR expires_at < now()
                          THEN now() + (v_days || ' days')::interval
                          ELSE expires_at + (v_days || ' days')::interval END,
        payment_order_id = p_order_id,
        updated_at = now()
    WHERE id = v_existing_id;
  ELSE
    INSERT INTO public.ai_subscriptions(user_id, plan_id, status, starts_at, expires_at, payment_order_id, messages_used_this_period)
    VALUES (v_uid, v_plan_id, 'active', now(), now() + (v_days || ' days')::interval, p_order_id, 0);
  END IF;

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
    RAISE EXCEPTION 'Not authorized';
  END IF;

  UPDATE public.payment_orders
  SET status = 'rejected',
      reviewed_by = auth.uid(),
      reviewed_at = now(),
      rejection_reason = p_reason
  WHERE id = p_order_id AND status IN ('pending','under_review');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found or already reviewed';
  END IF;

  RETURN true;
END;
$$;

GRANT EXECUTE ON FUNCTION public.approve_ai_subscription_order(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_payment_order(uuid, text) TO authenticated;
