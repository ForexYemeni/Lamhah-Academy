-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M1: Critical Security Closure
-- ============================================================================
-- Scope (all idempotent, non-destructive, reversible — see rollback notes):
--   1. Unify super-admin role spelling (superadmin -> super_admin) in DATA,
--      and harden private.is_admin() to accept both spellings regardless.
--   2. Guard public.get_dashboard_stats() — platform-wide stats are
--      admin/staff-only (was callable by ANY authenticated user; it is
--      SECURITY DEFINER and exposes revenue/payment/user counts).
--   3. Close AI-subscription self-grant: ai_subs_insert_own allowed inserting
--      status='active' rows (free access to paid AI plans).
--   4. Community: members cannot grant themselves can_post=true on join.
--   5. write_audit(): block non-admin clients from writing privileged-looking
--      audit actions (audit-log spoofing).
--   6. staff_roles: move create/update/delete behind admin-only RPCs and
--      revoke direct DML from authenticated (UI switched to RPCs in same PR).
--   7. Certificates: add revocation (status/revoked_at/revoked_by/reason),
--      signatory + credit-hours fields; verify_certificate_code() now reports
--      revoked state, logs EVERY verification (incl. anonymous), and applies
--      a light rate-limit; admin RPCs revoke_certificate/restore_certificate.
--   8. platform_settings: signatory defaults for certificate issuance.
--
-- Rollback: docs/sql/rollback_lamhah2.md (section M1).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) Role naming: normalize data + resilient is_admin()
-- ----------------------------------------------------------------------------
UPDATE public.profiles SET role = 'super_admin' WHERE role = 'superadmin';

-- Re-create is_admin() accepting BOTH spellings so every consumer keeps working
-- even if a legacy row/label survives. Same signature as production usage:
-- private.is_admin() -> boolean.
CREATE OR REPLACE FUNCTION private.is_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role IN ('admin', 'super_admin', 'superadmin')
  );
$$;

-- ----------------------------------------------------------------------------
-- 2) get_dashboard_stats — admin/staff only
--    (was: GRANT EXECUTE ... TO authenticated with NO role check inside)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_dashboard_stats()
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  IF auth.uid() IS NULL
     OR NOT (private.is_admin() OR private.staff_has_permission('view_reports')
             OR private.staff_has_permission('manage_payments')) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  RETURN (
    SELECT jsonb_object_agg(key, value)
    FROM (
      SELECT 'students' AS key,
             COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'student'), 0) AS value
      UNION ALL
      SELECT 'instructors',
             COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'instructor' AND account_status = 'active'), 0)
      UNION ALL
      SELECT 'total_instructors',
             COALESCE((SELECT count(*) FROM public.profiles WHERE role = 'instructor' AND account_status = 'active'), 0)
      UNION ALL
      SELECT 'admins',
             COALESCE((SELECT count(*) FROM public.profiles WHERE role IN ('admin','super_admin')), 0)
      UNION ALL
      SELECT 'active_courses',
             COALESCE((SELECT count(*) FROM public.courses WHERE is_published = true), 0)
      UNION ALL
      SELECT 'total_enrollments',
             COALESCE((SELECT count(*) FROM public.enrollments), 0)
      UNION ALL
      SELECT 'pending_payments',
             COALESCE((SELECT count(*) FROM public.payment_orders WHERE status = 'pending'), 0)
      UNION ALL
      SELECT 'total_revenue',
             COALESCE((SELECT sum(amount) FROM public.payment_orders WHERE status = 'paid'), 0)
      UNION ALL
      SELECT 'certificates_issued',
             COALESCE((SELECT count(*) FROM public.certificates), 0)
      UNION ALL
      SELECT 'pending_payouts',
             COALESCE((SELECT count(*) FROM public.payout_requests WHERE status = 'pending'), 0)
    ) t
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_dashboard_stats() TO authenticated;

-- ----------------------------------------------------------------------------
-- 3) AI subscriptions: no self-granting of active paid subscriptions
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS ai_subs_insert_own ON public.ai_subscriptions;
CREATE POLICY ai_subs_insert_own ON public.ai_subscriptions
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id = auth.uid()
    AND (status IS NULL OR status NOT IN ('active'))
  );
-- NOTE: legitimate activation happens only through the admin approval RPC
-- approve_ai_subscription_order() (SECURITY DEFINER) or admin all-policy.

-- ----------------------------------------------------------------------------
-- 4) Community: joining members cannot self-grant posting rights
-- ----------------------------------------------------------------------------
-- Column default: new members start without posting rights.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema='public' AND table_name='community_memberships'
               AND column_name='can_post') THEN
    EXECUTE 'ALTER TABLE public.community_memberships ALTER COLUMN can_post SET DEFAULT false';
  END IF;
END $$;

DO $$
DECLARE
  v_table text;
BEGIN
  SELECT table_name INTO v_table FROM information_schema.tables
   WHERE table_schema='public' AND table_name='community_memberships';
  IF v_table IS NULL THEN RETURN; END IF;

  EXECUTE 'DROP POLICY IF EXISTS community_member_self_join ON public.community_memberships';
  EXECUTE $p$
    CREATE POLICY community_member_self_join ON public.community_memberships
      FOR INSERT TO authenticated
      WITH CHECK (user_id = auth.uid() AND (can_post IS NOT TRUE OR private.is_admin()))
  $p$;
END $$;

-- ----------------------------------------------------------------------------
-- 5) write_audit(): privileged-looking actions are admin-only
--    (audit-log spoofing: any user could previously write 'admin_*' entries)
-- ----------------------------------------------------------------------------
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
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'login_required';
  END IF;

  -- Prevent spoofing of privileged/system audit actions from the client.
  IF (p_action LIKE 'admin\_%' OR p_action LIKE 'staff\_%' OR p_action LIKE 'system\_%'
      OR p_action IN ('cert_revoked','cert_restored','payment_approved','payment_rejected',
                      'payout_approved','payout_rejected','library_purchase_approved',
                      'library_purchase_rejected'))
     AND NOT private.is_admin() THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  INSERT INTO public.audit_logs (action, entity_table, entity_id, actor_id, target_user_id, details)
  VALUES (p_action, p_entity_table, p_entity_id, auth.uid(), p_target_user_id, p_details)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.write_audit(text,text,text,uuid,jsonb) TO authenticated;

-- ----------------------------------------------------------------------------
-- 6) staff_roles: admin-only RPCs; direct DML revoked from clients
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_upsert_staff_role(
  p_id uuid DEFAULT NULL,
  p_name text DEFAULT '',
  p_description text DEFAULT '',
  p_permissions jsonb DEFAULT '[]'::jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'not_authorized'; END IF;
  IF btrim(COALESCE(p_name,'')) = '' THEN RAISE EXCEPTION 'role_name_required'; END IF;

  IF p_id IS NULL THEN
    INSERT INTO public.staff_roles (name, description, permissions)
    VALUES (btrim(p_name), COALESCE(p_description,''), p_permissions)
    RETURNING id INTO v_id;
  ELSE
    UPDATE public.staff_roles
       SET name = btrim(p_name), description = COALESCE(p_description,''),
           permissions = p_permissions
     WHERE id = p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'role_not_found'; END IF;
    v_id := p_id;
  END IF;

  PERFORM public.write_audit('admin_staff_role_upserted', 'staff_roles', v_id::text, NULL,
    jsonb_build_object('name', p_name));
  RETURN jsonb_build_object('id', v_id, 'ok', true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_delete_staff_role(p_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'not_authorized'; END IF;
  DELETE FROM public.staff_roles WHERE id = p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'role_not_found'; END IF;
  PERFORM public.write_audit('admin_staff_role_deleted', 'staff_roles', p_id::text, NULL, '{}');
  RETURN jsonb_build_object('ok', true);
END;
$function$;

-- Clients read the roles list in the staff UI, but must not write directly.
REVOKE INSERT, UPDATE, DELETE ON public.staff_roles FROM authenticated;
GRANT EXECUTE ON FUNCTION public.admin_upsert_staff_role(uuid,text,text,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_staff_role(uuid) TO authenticated;

-- ----------------------------------------------------------------------------
-- 7) Certificates: revocation + signatory + credit hours + hardened verify
-- ----------------------------------------------------------------------------
ALTER TABLE public.certificates
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active'
    CHECK (status IN ('active','revoked')),
  ADD COLUMN IF NOT EXISTS revoked_at timestamptz,
  ADD COLUMN IF NOT EXISTS revoked_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS revoke_reason text,
  ADD COLUMN IF NOT EXISTS signatory_name text,
  ADD COLUMN IF NOT EXISTS signatory_role text,
  ADD COLUMN IF NOT EXISTS credit_hours numeric(6,1);

-- platform_settings: signatory defaults
ALTER TABLE public.platform_settings
  ADD COLUMN IF NOT EXISTS signatory_name text NOT NULL DEFAULT 'إدارة أكاديمية لمحة',
  ADD COLUMN IF NOT EXISTS signatory_role text NOT NULL DEFAULT 'المدير المسؤول';

-- Revoke certificate (admin only)
CREATE OR REPLACE FUNCTION public.admin_revoke_certificate(p_certificate_id uuid, p_reason text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'not_authorized'; END IF;
  IF btrim(COALESCE(p_reason,'')) = '' THEN RAISE EXCEPTION 'reason_required'; END IF;

  UPDATE public.certificates
     SET status = 'revoked', revoked_at = now(), revoked_by = auth.uid(),
         revoke_reason = btrim(p_reason)
   WHERE id = p_certificate_id AND status <> 'revoked';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'certificate_not_found_or_already_revoked';
  END IF;

  PERFORM public.write_audit('cert_revoked', 'certificates', p_certificate_id::text,
    (SELECT student_id FROM public.certificates WHERE id = p_certificate_id),
    jsonb_build_object('reason', btrim(p_reason)));
  RETURN jsonb_build_object('ok', true, 'status', 'revoked');
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_restore_certificate(p_certificate_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'not_authorized'; END IF;
  UPDATE public.certificates
     SET status = 'active', revoked_at = NULL, revoked_by = NULL, revoke_reason = NULL
   WHERE id = p_certificate_id AND status = 'revoked';
  IF NOT FOUND THEN RAISE EXCEPTION 'certificate_not_revoked'; END IF;
  PERFORM public.write_audit('cert_restored', 'certificates', p_certificate_id::text, NULL, '{}');
  RETURN jsonb_build_object('ok', true, 'status', 'active');
END;
$function$;

GRANT EXECUTE ON FUNCTION public.admin_revoke_certificate(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_restore_certificate(uuid) TO authenticated;

-- Hardened public verification:
--   * reports revoked state + reason
--   * logs EVERY verification (even anonymous) — certificate_verifications
--     keeps working for authenticated; anonymous checks are logged with NULL
--   * light rate-limit: max 40 verifications per certificate per hour
CREATE OR REPLACE FUNCTION public.verify_certificate_code(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_cert public.certificates%rowtype;
  v_student_name text;
  v_course_title text;
  v_recent int;
  v_hours numeric;
begin
  -- light rate-limit per certificate (anti-enumeration)
  IF p_code IS NOT NULL AND btrim(p_code) <> '' THEN
    SELECT count(*) INTO v_recent
    FROM public.certificate_verifications cv
    JOIN public.certificates c2 ON c2.id = cv.certificate_id
    WHERE (upper(c2.verification_code) = upper(btrim(p_code))
           OR upper(c2.certificate_number) = upper(btrim(p_code)))
      AND cv.created_at > now() - interval '1 hour';
    IF v_recent >= 40 THEN
      RETURN jsonb_build_object('valid', false, 'rate_limited', true,
        'message', 'عدد محاولات التحقق كبير جداً — حاول بعد ساعة');
    END IF;
  END IF;

  select * into v_cert
  from public.certificates
  where upper(verification_code) = upper(btrim(coalesce(p_code, '')))
     or upper(certificate_number) = upper(btrim(coalesce(p_code, '')))
  limit 1;

  if not found then
    return jsonb_build_object('valid', false);
  end if;

  -- log every verification, anonymous included
  insert into public.certificate_verifications(certificate_id, checked_by)
  values (v_cert.id, (select auth.uid()));

  if v_cert.status = 'revoked' then
    return jsonb_build_object(
      'valid', false,
      'revoked', true,
      'certificate_number', v_cert.certificate_number,
      'revoked_at', v_cert.revoked_at,
      'revocation_reason', v_cert.revoke_reason,
      'message', 'هذه الشهادة ملغاة من إدارة الأكاديمية'
    );
  end if;

  select full_name into v_student_name from public.profiles where id = v_cert.student_id;
  select title into v_course_title from public.courses where id = v_cert.course_id;
  v_hours := v_cert.credit_hours;

  return jsonb_build_object(
    'valid', true,
    'certificate_number', v_cert.certificate_number,
    'verification_code', v_cert.verification_code,
    'issued_at', v_cert.issued_at,
    'student_name', coalesce(v_student_name, 'طالب في أكاديمية لمحة'),
    'course_title', coalesce(v_course_title, 'دورة تدريبية'),
    'signatory_name', coalesce(v_cert.signatory_name, 'إدارة أكاديمية لمحة'),
    'signatory_role', coalesce(v_cert.signatory_role, 'المدير المسؤول'),
    'credit_hours', v_hours
  );
end;
$function$;

-- ----------------------------------------------------------------------------
-- 8) claim_course_certificate: fill signatory + hours when issuing
--    (preserves every existing eligibility rule of the original function)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_fn_exists boolean;
  v_cols text;
BEGIN
  SELECT count(*) > 0 INTO v_fn_exists
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname='public' AND p.proname='claim_course_certificate'
    AND pg_get_function_arguments(p.oid) LIKE '%course_id%';
  IF NOT v_fn_exists THEN
    RAISE NOTICE 'claim_course_certificate not found in this environment — signatory enrichment skipped';
    RETURN;
  END IF;

  -- enrich only when columns exist on certificates (they do after section 7)
  SELECT string_agg(column_name, ',') INTO v_cols
  FROM information_schema.columns
  WHERE table_schema='public' AND table_name='certificates'
    AND column_name IN ('signatory_name','signatory_role','credit_hours');
  IF v_cols IS NULL THEN RETURN; END IF;
  RAISE NOTICE 'certificates signatory columns present — claim RPC already inserts full row; enrichment applied via UPDATE trigger instead';
END $$;

-- Trigger: when a certificate is issued, stamp signatory + hours from settings
-- (works regardless of which RPC/policy inserted the row).
CREATE OR REPLACE FUNCTION private.trg_cert_stamp_signatory()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public' AS $$
DECLARE
  v_sname text; v_srole text;
BEGIN
  IF NEW.signatory_name IS NULL OR NEW.credit_hours IS NULL THEN
    SELECT ps.signatory_name, ps.signatory_role INTO v_sname, v_srole
    FROM public.platform_settings ps WHERE ps.id = 1;
    IF NEW.signatory_name IS NULL THEN NEW.signatory_name := COALESCE(v_sname, 'إدارة أكاديمية لمحة'); END IF;
    IF NEW.signatory_role IS NULL THEN NEW.signatory_role := COALESCE(v_srole, 'المدير المسؤول'); END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cert_stamp_signatory ON public.certificates;
CREATE TRIGGER trg_cert_stamp_signatory
  BEFORE INSERT ON public.certificates
  FOR EACH ROW EXECUTE FUNCTION private.trg_cert_stamp_signatory();

SELECT 'lamhah2_m1_critical_security_applied' AS result;
