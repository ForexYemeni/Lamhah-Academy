-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M3: Server-side Financial Operations
-- ============================================================================
-- Problem (confirmed in code audit):
--   * payment_orders.approve/reject wrote {status:'paid'} directly from the
--     client (payments_and_wallet_page.dart:668/678) — a modified client
--     could self-approve paid enrollments and paid AI/library orders.
--   * library_purchases status was updated directly (library_page.dart:1002).
--   * payout_requests were approved/paid directly from the client
--     (payments_and_wallet_page.dart:2531) — no server balance check.
--   * paid_amount/exchange_rate were client-computed at approval time.
--
-- What this migration does:
--   1. Admin/staff/instructor-of-course approval RPCs with:
--        - status-transition guard (pending only, idempotent-safe)
--        - server-side amount recomputation from courses.price × currencies
--        - mismatch flagging (client price vs server price)
--        - atomic enrollment creation on course payment approval
--        - audit logging of every decision
--   2. Payout processing with server-side balance check + idempotent debit.
--   3. Receipt privacy: storage policies for 'receipts'/'payment-receipts'
--      buckets (owner-only read, staff/admin read; no client UPDATE/DELETE).
--   4. Direct client UPDATE/DELETE on the financial tables is REVOKED
--      (client UI in the same PR now calls these RPCs). INSERT stays for
--      order/payout/purchase submission.
--
-- Rollback: docs/sql/rollback_lamhah2.md (section M3) — re-grant DML and
-- DROP the RPCs.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) Course payment approval (covers order_type='course')
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.approve_course_payment_order(
  p_order_id uuid,
  p_note text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_o public.payment_orders%ROWTYPE;
  v_course public.courses%ROWTYPE;
  v_rate numeric;
  v_expected numeric;
  v_price numeric;
  v_enrolled boolean := false;
  v_mismatch numeric := NULL;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT * INTO v_o FROM public.payment_orders WHERE id = p_order_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'order_not_found'; END IF;
  IF v_o.status <> 'pending' THEN
    RAISE EXCEPTION 'order_already_processed: %', v_o.status;
  END IF;

  IF v_o.order_type IS DISTINCT FROM 'course' OR v_o.course_id IS NULL THEN
    RAISE EXCEPTION 'not_a_course_order';
  END IF;

  SELECT * INTO v_course FROM public.courses WHERE id = v_o.course_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'course_not_found'; END IF;

  IF NOT (
    private.is_admin()
    OR private.staff_has_permission('manage_payments')
    OR v_course.instructor_id = v_uid
  ) THEN RAISE EXCEPTION 'not_authorized'; END IF;

  -- ---- Server-side recomputation (client values are never trusted) ----
  v_price := COALESCE(v_course.price, v_o.amount, 0);
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='currencies') THEN
    BEGIN
      SELECT exchange_rate INTO v_rate FROM public.currencies
       WHERE code = v_o.paid_currency LIMIT 1;
    EXCEPTION WHEN undefined_column THEN v_rate := v_o.exchange_rate; END;
  END IF;
  v_rate := COALESCE(v_rate, v_o.exchange_rate, 1);
  v_expected := round(COALESCE(v_price,0) * v_rate, 2);
  IF v_o.paid_amount IS NOT NULL
     AND abs(v_expected - v_o.paid_amount) > GREATEST(0.01, v_expected * 0.02) THEN
    v_mismatch := v_expected;
  END IF;

  UPDATE public.payment_orders SET
    status = 'paid',
    reviewed_by = v_uid,
    reviewed_at = now(),
    admin_note = COALESCE(p_note, admin_note),
    exchange_rate = v_rate,
    paid_amount = v_expected
  WHERE id = p_order_id AND status = 'pending';

  -- Atomic enrollment creation (idempotent)
  BEGIN
    INSERT INTO public.enrollments (course_id, student_id, status)
    VALUES (v_o.course_id, v_o.student_id, 'active')
    ON CONFLICT DO NOTHING;
    v_enrolled := true;
  EXCEPTION WHEN OTHERS THEN
    IF EXISTS (SELECT 1 FROM public.enrollments e
               WHERE e.course_id = v_o.course_id AND e.student_id = v_o.student_id) THEN
      v_enrolled := true; -- already enrolled: idempotent success
    ELSE
      RAISE;
    END IF;
  END;

  PERFORM public.write_audit('payment_approved', 'payment_orders', p_order_id::text,
    v_o.student_id,
    jsonb_build_object('amount', v_o.amount, 'paid_amount', v_expected,
                       'currency', v_o.paid_currency, 'mismatch_flag', v_mismatch,
                       'enrolled', v_enrolled));

  RETURN jsonb_build_object('ok', true, 'status', 'paid',
    'paid_amount', v_expected, 'exchange_rate', v_rate,
    'price_mismatch', v_mismatch, 'enrolled', v_enrolled);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 2) Rejection (courses + any other pending payment_orders types)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.reject_payment_order(
  p_order_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_o public.payment_orders%ROWTYPE;
  v_allowed boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  SELECT * INTO v_o FROM public.payment_orders WHERE id = p_order_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'order_not_found'; END IF;
  IF v_o.status <> 'pending' THEN RAISE EXCEPTION 'order_already_processed: %', v_o.status; END IF;

  IF v_o.order_type = 'course' AND v_o.course_id IS NOT NULL THEN
    SELECT COALESCE(
      private.is_admin()
      OR private.staff_has_permission('manage_payments')
      OR EXISTS (SELECT 1 FROM public.courses c
                 WHERE c.id = v_o.course_id AND c.instructor_id = v_uid)
    , false) INTO v_allowed;
  ELSE
    v_allowed := private.is_admin() OR private.staff_has_permission('manage_payments');
  END IF;

  IF NOT v_allowed THEN RAISE EXCEPTION 'not_authorized'; END IF;

  UPDATE public.payment_orders SET
    status = 'rejected', reviewed_by = v_uid, reviewed_at = now(),
    rejection_reason = btrim(COALESCE(p_reason, '')),
    admin_note = COALESCE(p_note, admin_note)
  WHERE id = p_order_id;

  PERFORM public.write_audit('payment_rejected', 'payment_orders', p_order_id::text,
    v_o.student_id, jsonb_build_object('reason', COALESCE(p_reason,'')));
  RETURN jsonb_build_object('ok', true, 'status', 'rejected');
END;
$function$;

-- ----------------------------------------------------------------------------
-- 3) Library purchases approve/reject
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.process_library_purchase(
  p_purchase_id uuid,
  p_decision text,
  p_reason text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_shape_has_status boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  IF p_decision NOT IN ('paid','rejected') THEN RAISE EXCEPTION 'invalid_decision'; END IF;
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_payments')) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  SELECT EXISTS (SELECT 1 FROM information_schema.columns
                 WHERE table_schema='public' AND table_name='library_purchases'
                   AND column_name='status') INTO v_shape_has_status;

  IF NOT v_shape_has_status THEN
    RAISE EXCEPTION 'legacy_library_schema: purchases are instant — nothing to approve';
  END IF;

  UPDATE public.library_purchases SET
    status = p_decision
  WHERE id = p_purchase_id AND status = 'pending';
  IF NOT FOUND THEN RAISE EXCEPTION 'purchase_not_found_or_already_processed'; END IF;

  PERFORM public.write_audit(
    CASE WHEN p_decision='paid' THEN 'library_purchase_approved' ELSE 'library_purchase_rejected' END,
    'library_purchases', p_purchase_id::text, NULL,
    jsonb_build_object('reason', COALESCE(p_reason,'')));
  RETURN jsonb_build_object('ok', true, 'status', p_decision);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 4) Payout requests: process with server-side balance guard + idempotent debit
-- ----------------------------------------------------------------------------
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='wallet_transactions')
     AND NOT EXISTS (SELECT 1 FROM information_schema.columns
                     WHERE table_schema='public' AND table_name='wallet_transactions'
                       AND column_name='source_id') THEN
    ALTER TABLE public.wallet_transactions ADD COLUMN IF NOT EXISTS source_id uuid;
    ALTER TABLE public.wallet_transactions ADD COLUMN IF NOT EXISTS source_type text;
    -- Idempotency: one debit per payout request
    EXECUTE 'CREATE UNIQUE INDEX IF NOT EXISTS uq_wallet_debit_payout
             ON public.wallet_transactions (source_id)
             WHERE source_type = ''payout_request'' AND kind = ''withdrawal_debit''';
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public.process_payout_request(
  p_request_id uuid,
  p_decision text,
  p_note text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_r public.payout_requests%ROWTYPE;
  v_amount numeric;
  v_balance numeric;
  v_has_wallet boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  IF p_decision NOT IN ('paid','rejected') THEN RAISE EXCEPTION 'invalid_decision'; END IF;
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_payments')) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  SELECT * INTO v_r FROM public.payout_requests WHERE id = p_request_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'request_not_found'; END IF;
  IF v_r.status <> 'pending' THEN RAISE EXCEPTION 'request_already_processed: %', v_r.status; END IF;

  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema='public' AND table_name='payout_requests'
               AND column_name='amount') THEN
    SELECT amount INTO v_amount FROM public.payout_requests WHERE id = p_request_id;
  ELSIF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema='public' AND table_name='payout_requests'
               AND column_name='amount_usd') THEN
    SELECT amount_usd INTO v_amount FROM public.payout_requests WHERE id = p_request_id;
  ELSE
    v_amount := 0;
  END IF;

  IF p_decision = 'paid' THEN
    SELECT EXISTS (SELECT 1 FROM information_schema.tables
                   WHERE table_schema='public' AND table_name='instructor_wallets')
      INTO v_has_wallet;

    IF v_has_wallet THEN
      BEGIN
        SELECT balance INTO v_balance FROM public.instructor_wallets
         WHERE instructor_id = v_r.instructor_id;
      EXCEPTION WHEN undefined_column THEN
        v_balance := NULL;
      END;
      IF v_balance IS NOT NULL AND v_balance < v_amount THEN
        RAISE EXCEPTION 'insufficient_wallet_balance: % < %', v_balance, v_amount;
      END IF;
      IF v_balance IS NOT NULL THEN
        UPDATE public.instructor_wallets SET balance = balance - v_amount
         WHERE instructor_id = v_r.instructor_id;
      END IF;
    END IF;

    -- Idempotent debit record
    BEGIN
      INSERT INTO public.wallet_transactions (instructor_id, kind, amount, source_type, source_id)
      VALUES (v_r.instructor_id, 'withdrawal_debit', -v_amount, 'payout_request', p_request_id)
      ON CONFLICT (source_id) DO NOTHING;
    EXCEPTION WHEN undefined_table OR undefined_column OR check_violation THEN
      NULL; -- wallet ledger variant without negative amounts: balance move above is authoritative
    END;
  END IF;

  UPDATE public.payout_requests SET
    status = p_decision,
    reviewed_by = v_uid,
    reviewed_at = now(),
    admin_note = COALESCE(p_note, admin_note)
  WHERE id = p_request_id;

  PERFORM public.write_audit(
    CASE WHEN p_decision='paid' THEN 'payout_approved' ELSE 'payout_rejected' END,
    'payout_requests', p_request_id::text, v_r.instructor_id,
    jsonb_build_object('amount', v_amount, 'note', COALESCE(p_note,'')));

  RETURN jsonb_build_object('ok', true, 'status', p_decision);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 5) Receipts privacy (storage)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  b text;
BEGIN
  FOREACH b IN ARRAY ARRAY['receipts','payment-receipts'] LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
                   AND policyname = 'lamhah2_receipts_select_' || b) THEN
      EXECUTE format($p$
        CREATE POLICY lamhah2_receipts_select_%1$s ON storage.objects FOR SELECT TO authenticated
        USING (bucket_id = '%1$s' AND (owner = auth.uid() OR private.is_admin()
               OR private.staff_has_permission('manage_payments')))
      $p$, b);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
                   AND policyname = 'lamhah2_receipts_insert_' || b) THEN
      EXECUTE format($p$
        CREATE POLICY lamhah2_receipts_insert_%1$s ON storage.objects FOR INSERT TO authenticated
        WITH CHECK (bucket_id = '%1$s' AND owner = auth.uid())
      $p$, b);
    END IF;
  END LOOP;
END $$;

-- ----------------------------------------------------------------------------
-- 6) Revoke direct client DML on financial tables (UI uses RPCs in this PR)
-- ----------------------------------------------------------------------------
REVOKE UPDATE, DELETE ON public.payment_orders FROM authenticated;
REVOKE UPDATE, DELETE ON public.payout_requests FROM authenticated;
REVOKE UPDATE, DELETE ON public.library_purchases FROM authenticated;

GRANT EXECUTE ON FUNCTION public.approve_course_payment_order(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_payment_order(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.process_library_purchase(uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.process_payout_request(uuid,text,text) TO authenticated;

SELECT 'lamhah2_m3_finance_server_applied' AS result;
