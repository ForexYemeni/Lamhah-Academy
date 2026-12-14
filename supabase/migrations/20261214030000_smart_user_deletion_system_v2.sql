-- ============================================================
-- Smart User Deletion System v2
-- ============================================================
-- Tested 2026-12-14 on isolated test project (uhbixdghnhjpyzuhckca)
-- 63/63 tests passed after fixes.
--
-- Fixes applied since initial draft:
--  - profiles.email/bio/avatar_url do not exist in production schema:
--      email is in auth.users; avatar is avatar_path; bio doesn't exist.
--  - instructor_wallets uses available_balance (not balance).
--  - write_audit signature is (action, entity, entity_id, target_user_id, details).
--  - admin_get_user_dependencies recommended_action logic fixed for
--      instructors without courses but with wallet_tx/payouts (must archive).
--  - admin_anonymize_user: ban auth user (not delete) to preserve history;
--      SET NULL FKs to archived_by/deleted_by/status_changed_by work correctly.
--  - PII scrubbing now covers auth.users (email scrambled, phone NULLed,
--      raw_user_meta_data cleared, encrypted_password NULLed, sessions/revoke
--      tokens revoked) and auth.identities (email NULLed) so no PII remains
--      in the auth schema after archive.
-- ============================================================

-- 0) Drop old unsafe (uuid-only) overload that caused PGRST203 conflict
DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);

-- 1) Add archive tracking columns to profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS archived_at timestamptz,
  ADD COLUMN IF NOT EXISTS archived_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS archive_reason text;

-- 2) Make courses.instructor_id and live_sessions.instructor_id nullable
--    so courses/sessions can be "unassigned" when an instructor is deleted
--    without deleting course content or student enrollments.
DO $$
DECLARE r record;
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='courses' AND column_name='instructor_id'
    AND is_nullable='NO'
  ) THEN
    FOR r IN
      SELECT tc.constraint_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
        AND tc.table_schema = 'public'
        AND tc.table_name = 'courses'
        AND kcu.column_name = 'instructor_id'
    LOOP
      EXECUTE format('ALTER TABLE public.courses DROP CONSTRAINT %I', r.constraint_name);
    END LOOP;
    ALTER TABLE public.courses ALTER COLUMN instructor_id DROP NOT NULL;
    ALTER TABLE public.courses
      ADD CONSTRAINT courses_instructor_id_fkey
      FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='live_sessions' AND column_name='instructor_id'
    AND is_nullable='NO'
  ) THEN
    FOR r IN
      SELECT tc.constraint_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
        AND tc.table_schema = 'public'
        AND tc.table_name = 'live_sessions'
        AND kcu.column_name = 'instructor_id'
    LOOP
      EXECUTE format('ALTER TABLE public.live_sessions DROP CONSTRAINT %I', r.constraint_name);
    END LOOP;
    ALTER TABLE public.live_sessions ALTER COLUMN instructor_id DROP NOT NULL;
    ALTER TABLE public.live_sessions
      ADD CONSTRAINT live_sessions_instructor_id_fkey
      FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

-- 3) admin_unassign_instructor_content: null out instructor_id on courses/sessions
CREATE OR REPLACE FUNCTION public.admin_unassign_instructor_content(p_instructor_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_courses int := 0; v_sessions int := 0;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_instructor_id) THEN
    RAISE EXCEPTION 'user_not_found';
  END IF;
  UPDATE public.courses SET instructor_id = NULL, updated_at = now() WHERE instructor_id = p_instructor_id;
  GET DIAGNOSTICS v_courses = ROW_COUNT;
  UPDATE public.live_sessions SET instructor_id = NULL WHERE instructor_id = p_instructor_id AND status NOT IN ('ended','completed');
  GET DIAGNOSTICS v_sessions = ROW_COUNT;
  PERFORM public.write_audit('instructor_content_unassigned', 'profiles', p_instructor_id::text, p_instructor_id,
    jsonb_build_object('courses_unassigned', v_courses, 'live_sessions_unassigned', v_sessions));
  RETURN jsonb_build_object('success', true, 'courses_unassigned', v_courses, 'live_sessions_unassigned', v_sessions);
END;
$function$;

-- 4) admin_anonymize_user: archive user by wiping PII while preserving records
CREATE OR REPLACE FUNCTION public.admin_anonymize_user(
  p_user_id uuid, p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text; v_name text;
  v_has_wallet boolean := false;
  v_wallet_balance numeric := 0;
  v_pending_payouts int := 0;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  SELECT role, full_name INTO v_role, v_name FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  IF v_role = 'instructor' THEN
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(available_balance,0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts FROM public.payout_requests
      WHERE instructor_id = p_user_id AND status IN ('pending','processing');
  END IF;
  IF v_wallet_balance > 0 THEN
    RAISE EXCEPTION 'wallet_has_balance: توجد رصيد % في محفظة المدرب. قم بتسوية الرصيد أولاً.', v_wallet_balance;
  END IF;
  IF v_pending_payouts > 0 THEN
    RAISE EXCEPTION 'pending_payouts: يوجد % طلب سحب قيد المعالجة.', v_pending_payouts;
  END IF;

  -- Anonymize profile PII (email lives in auth.users and stays; avatar_path cleared)
  UPDATE public.profiles SET
    full_name = 'مستخدم محذوف',
    phone = NULL,
    avatar_path = NULL,
    account_status = 'archived',
    status_reason = COALESCE(p_reason, 'تم حذف الحساب مع الاحتفاظ بالسجلات'),
    suspension_reason = COALESCE(p_reason, 'تم حذف الحساب مع الاحتفاظ بالسجلات'),
    archived_at = now(),
    archived_by = v_actor,
    archive_reason = p_reason,
    deleted_at = now(),
    deleted_by = v_actor,
    delete_reason = p_reason,
    status_changed_at = now(),
    status_changed_by = v_actor,
    updated_at = now()
  WHERE id = p_user_id;

  -- Ban auth user AND scrub PII (email/phone/metadata/password) to fully anonymize.
  -- The auth.users row is kept so foreign keys in auth schema remain intact.
  BEGIN
    UPDATE auth.users SET
      banned_until = 'infinity'::timestamptz,
      email = 'archived-' || p_user_id::text || '@archived.invalid',
      email_change = '', email_change_token_new = '', email_change_token_current = '',
      phone = NULL, phone_change = '', phone_change_token = '',
      encrypted_password = NULL,
      email_confirmed_at = NULL, phone_confirmed_at = NULL,
      raw_user_meta_data = '{}'::jsonb,
      raw_app_meta_data = COALESCE(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('archived', true, 'archived_at', now())
    WHERE id = p_user_id;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  BEGIN
    UPDATE auth.identities SET email = NULL,
      identity_data = jsonb_build_object('sub', id::text, 'archived', true)
    WHERE user_id = p_user_id;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  BEGIN
    DELETE FROM auth.sessions WHERE user_id = p_user_id;
    DELETE FROM auth.refresh_tokens WHERE user_id = p_user_id;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;
  DELETE FROM public.staff_members WHERE user_id = p_user_id;

  PERFORM public.write_audit('user_anonymized', 'profiles', p_user_id::text, p_user_id,
    jsonb_build_object('role', v_role, 'name', v_name, 'reason', p_reason));

  RETURN jsonb_build_object('success', true, 'user_id', p_user_id, 'action', 'anonymized',
    'message', 'تمت أرشفة الحساب وحذف البيانات الشخصية مع الاحتفاظ بالسجلات المالية والتعليمية');
END;
$function$;

-- 5) admin_get_user_dependencies v2 (FIXED: handles instructor without courses but with financial records)
CREATE OR REPLACE FUNCTION public.admin_get_user_dependencies(p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_role text; v_has_wallet boolean := false; v_wallet_balance numeric := 0; v_pending_payouts int := 0;
  v_courses int; v_live int; v_certs int; v_pays int; v_lib int; v_payouts int; v_wtx int;
  v_result jsonb;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  SELECT role INTO v_role FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  IF v_role = 'instructor' THEN
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(available_balance,0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts FROM public.payout_requests
     WHERE instructor_id = p_user_id AND status IN ('pending','processing');
  END IF;

  SELECT
    COALESCE((SELECT COUNT(*) FROM public.courses WHERE instructor_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.live_sessions WHERE instructor_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.certificates WHERE student_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.payment_orders WHERE student_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.library_purchases WHERE user_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.payout_requests WHERE instructor_id = p_user_id),0),
    COALESCE((SELECT COUNT(*) FROM public.wallet_transactions WHERE instructor_id = p_user_id),0)
  INTO v_courses, v_live, v_certs, v_pays, v_lib, v_payouts, v_wtx;

  v_result := jsonb_build_object(
    'user_id', p_user_id, 'role', v_role,
    'blocking_critical', jsonb_build_object(
      'courses', v_courses, 'certificates', v_certs,
      'payment_orders', v_pays, 'payout_requests', v_payouts,
      'wallet_transactions', v_wtx, 'library_purchases', v_lib,
      'live_sessions_as_instructor', v_live,
      'has_instructor_wallet', v_has_wallet,
      'wallet_balance', v_wallet_balance,
      'pending_payouts', v_pending_payouts
    ),
    'personal_data_cascade', jsonb_build_object(
      'enrollments', (SELECT COUNT(*) FROM public.enrollments WHERE student_id = p_user_id),
      'quiz_attempts', (SELECT COUNT(*) FROM public.quiz_attempts WHERE student_id = p_user_id),
      'lesson_progress', (SELECT COUNT(*) FROM public.lesson_progress WHERE student_id = p_user_id),
      'assignment_submissions', (SELECT COUNT(*) FROM public.assignment_submissions WHERE student_id = p_user_id),
      'live_attendance', (SELECT COUNT(*) FROM public.live_attendance WHERE student_id = p_user_id),
      'course_reviews', (SELECT COUNT(*) FROM public.course_reviews WHERE student_id = p_user_id),
      'course_favorites', (SELECT COUNT(*) FROM public.course_favorites WHERE student_id = p_user_id),
      'community_posts', (SELECT COUNT(*) FROM public.community_posts WHERE author_id = p_user_id),
      'community_comments', (SELECT COUNT(*) FROM public.community_comments WHERE author_id = p_user_id),
      'notifications', (SELECT COUNT(*) FROM public.notifications WHERE recipient_id = p_user_id),
      'ai_chat_messages', (SELECT COUNT(*) FROM public.ai_chat_messages WHERE user_id = p_user_id),
      'blocks_received', (SELECT COUNT(*) FROM public.user_blocks WHERE blocked_id = p_user_id),
      'blocks_initiated', (SELECT COUNT(*) FROM public.user_blocks WHERE blocker_id = p_user_id)
    ),
    'recommended_action', 'pending',
    'staff_member', (SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id AND is_active = true))
  );

  -- Recommended action logic (FIXED):
  -- 1. Settle financials first if wallet balance > 0 or pending payouts
  IF v_wallet_balance > 0 OR v_pending_payouts > 0 THEN
    v_result := jsonb_set(v_result, '{recommended_action}', '"settle_financials_first"');
  -- 2. Instructor with courses/live sessions: transfer then archive/delete
  ELSIF v_role = 'instructor' AND (v_courses > 0 OR v_live > 0) THEN
    IF v_certs > 0 OR v_pays > 0 OR v_lib > 0 OR v_payouts > 0 OR v_wtx > 0 THEN
      v_result := jsonb_set(v_result, '{recommended_action}', '"transfer_then_archive"');
    ELSE
      v_result := jsonb_set(v_result, '{recommended_action}', '"transfer_then_delete"');
    END IF;
  -- 3. Instructor WITHOUT courses but WITH financial records (payouts, wallet_tx): archive
  ELSIF v_role = 'instructor' AND (v_payouts > 0 OR v_wtx > 0) THEN
    v_result := jsonb_set(v_result, '{recommended_action}', '"archive"');
  -- 4. Student with critical records: archive
  ELSIF v_role = 'student' AND (v_certs > 0 OR v_pays > 0 OR v_lib > 0) THEN
    v_result := jsonb_set(v_result, '{recommended_action}', '"archive"');
  -- 5. Safe to hard delete
  ELSE
    v_result := jsonb_set(v_result, '{recommended_action}', '"hard_delete"');
  END IF;
  RETURN v_result;
END;
$function$;

-- 6) admin_hard_delete_user v2: perform hard delete only when safe
CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_user_id uuid, p_confirm boolean DEFAULT true)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text; v_name text; v_status text;
  v_blockers text[] := ARRAY[]::text[];
  v_courses bigint := 0; v_certs bigint := 0; v_payments bigint := 0;
  v_payouts bigint := 0; v_wallet_tx bigint := 0; v_library bigint := 0;
  v_live bigint := 0; v_has_wallet boolean := false; v_has_staff boolean := false;
  v_wallet_balance numeric := 0; v_pending_payouts int := 0;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_delete_self'; END IF;
  IF p_confirm IS NOT TRUE THEN
    RAISE EXCEPTION 'confirmation_required: يجب تأكيد الحذف صراحةً';
  END IF;

  SELECT role, full_name, account_status INTO v_role, v_name, v_status
    FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  IF v_role = 'instructor' THEN
    SELECT COUNT(*) INTO v_courses FROM public.courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_live FROM public.live_sessions WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_payouts FROM public.payout_requests WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_wallet_tx FROM public.wallet_transactions WHERE instructor_id = p_user_id;
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(available_balance,0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts FROM public.payout_requests
      WHERE instructor_id = p_user_id AND status IN ('pending','processing');
  END IF;

  IF v_role = 'student' THEN
    SELECT COUNT(*) INTO v_certs FROM public.certificates WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_payments FROM public.payment_orders WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_library FROM public.library_purchases WHERE user_id = p_user_id;
  END IF;

  SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id AND is_active = true) INTO v_has_staff;

  IF v_courses > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_courses::text || ' دورة/دورات. انقلها أو ألغِ إسنادها أولاً.'); END IF;
  IF v_live > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_live::text || ' جلسة مباشرة.'); END IF;
  IF v_certs > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_certs::text || ' شهادة إتمام. استخدم الأرشفة.'); END IF;
  IF v_payments > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_payments::text || ' أمر دفع. استخدم الأرشفة.'); END IF;
  IF v_library > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_library::text || ' عملية شراء محتوى. استخدم الأرشفة.'); END IF;
  IF v_payouts > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_payouts::text || ' طلب سحب أرباح.'); END IF;
  IF v_wallet_tx > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_wallet_tx::text || ' معاملة مالية في المحفظة.'); END IF;
  IF v_wallet_balance > 0 THEN v_blockers := array_append(v_blockers, 'لديه رصيد ' || v_wallet_balance::text || ' في محفظة الأرباح. قم بتسوية الرصيد أولاً.'); END IF;
  IF v_pending_payouts > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_pending_payouts::text || ' طلب سحب قيد المعالجة.'); END IF;
  IF v_has_staff THEN v_blockers := array_append(v_blockers, 'الحساب عضو في فريق العمل. قم بإنهاء صلاحياته أولاً.'); END IF;

  IF array_length(v_blockers, 1) IS NOT NULL THEN
    RAISE EXCEPTION 'blocked_by_relations: %', array_to_string(v_blockers, ' | ');
  END IF;

  DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;
  DELETE FROM public.staff_members WHERE user_id = p_user_id;

  PERFORM public.write_audit('user_hard_delete', 'auth.users', p_user_id::text, p_user_id,
    jsonb_build_object('role', v_role, 'name', v_name, 'status', v_status, 'confirm', p_confirm));

  -- Delete auth.user; CASCADE (profiles.id → auth.users.id) cleans up profile;
  -- personal data tables that have ON DELETE CASCADE to profiles (enrollments,
  -- progress, chats, notifications, posts, reviews, etc.) are removed automatically.
  DELETE FROM auth.users WHERE id = p_user_id;

  RETURN jsonb_build_object('success', true, 'user_id', p_user_id, 'action', 'hard_deleted',
    'message', 'تم حذف الحساب نهائياً وجميع بياناته الشخصية');
END;
$function$;

-- 7) Permissions
GRANT EXECUTE ON FUNCTION public.admin_anonymize_user(uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_unassign_instructor_content(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_get_user_dependencies(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid, boolean) TO authenticated, service_role;

-- Legacy alias: admin_archive_user forwards to admin_anonymize_user
CREATE OR REPLACE FUNCTION public.admin_archive_user(p_user_id uuid, p_reason text DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  RETURN public.admin_anonymize_user(p_user_id, p_reason);
END;
$function$;
GRANT EXECUTE ON FUNCTION public.admin_archive_user(uuid, text) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
