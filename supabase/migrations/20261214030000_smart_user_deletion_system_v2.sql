-- ============================================================
-- Smart User Deletion System v2
-- ============================================================
-- Changes:
-- 1. Drops old unsafe (uuid) overload of admin_hard_delete_user
-- 2. Makes courses.instructor_id and live_sessions.instructor_id nullable
--    so courses/sessions can be "unassigned" when an instructor is deleted
--    without deleting the course content or student enrollments.
-- 3. Adds admin_anonymize_user RPC: archives a user by wiping PII but
--    preserving all financial/certificate records. Sets account_status='archived',
--    clears full_name/phone/email/avatar, and deletes auth.users entry.
-- 4. Adds admin_unassign_instructor_content RPC: sets instructor_id=NULL on
--    courses/live_sessions for an instructor being removed.
-- 5. Rewrites admin_hard_delete_user(uuid, boolean) to offer a smart path:
--      - If only CASCADE-backed personal data remains (chats, progress, etc.),
--        performs hard delete (CASCADE cleans those up).
--      - If NO ACTION records exist (financial/certificates/courses/wallets),
--        RAISES EXCEPTION with structured details so UI can offer archive/transfer.
-- 6. Adds archived_at, archived_by to profiles (for audit trail).
-- ============================================================

-- 0) Ensure we have proper overload resolution first
DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);

-- 1) Add archive tracking columns to profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS archived_at timestamptz,
  ADD COLUMN IF NOT EXISTS archived_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS archive_reason text;

-- 2) Make course/session instructor nullable so courses can be unassigned
-- First drop dependent FK constraints, then re-add with ON DELETE SET NULL
DO $$
DECLARE r record;
BEGIN
  -- courses.instructor_id
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='courses' AND column_name='instructor_id'
    AND is_nullable='NO'
  ) THEN
    -- Find and drop the FK constraint, then re-add as SET NULL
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

  -- live_sessions.instructor_id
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
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
DECLARE
  v_courses int := 0;
  v_sessions int := 0;
  v_actor uuid := auth.uid();
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_instructor_id) THEN
    RAISE EXCEPTION 'user_not_found';
  END IF;

  UPDATE public.courses SET instructor_id = NULL, updated_at = now()
   WHERE instructor_id = p_instructor_id;
  GET DIAGNOSTICS v_courses = ROW_COUNT;

  UPDATE public.live_sessions SET instructor_id = NULL
   WHERE instructor_id = p_instructor_id AND status NOT IN ('ended','completed');
  GET DIAGNOSTICS v_sessions = ROW_COUNT;

  PERFORM public.write_audit('instructor_content_unassigned', 'profiles',
    p_instructor_id::text, v_actor,
    jsonb_build_object('courses_unassigned', v_courses, 'live_sessions_unassigned', v_sessions));

  RETURN jsonb_build_object(
    'success', true,
    'courses_unassigned', v_courses,
    'live_sessions_unassigned', v_sessions
  );
END;
$function$;

-- 4) admin_anonymize_user: archive user by wiping PII while preserving records
--    This handles cases where financial/certificate records must remain.
CREATE OR REPLACE FUNCTION public.admin_anonymize_user(
  p_user_id uuid,
  p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text;
  v_name text;
  v_has_wallet boolean := false;
  v_wallet_balance numeric := 0;
  v_pending_payouts int := 0;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN
    RAISE EXCEPTION 'cannot_modify_self';
  END IF;

  SELECT role, full_name INTO v_role, v_name
    FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  -- If instructor has wallet with positive balance or pending payouts, refuse
  -- (financial records must be settled first by an admin with finance permission)
  IF v_role = 'instructor' THEN
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(balance, 0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts
      FROM public.payout_requests
      WHERE instructor_id = p_user_id AND status IN ('pending','processing');
  END IF;

  IF v_wallet_balance > 0 THEN
    RAISE EXCEPTION 'wallet_has_balance: توجد رصيد % في محفظة المدرب. قم بتسوية الرصيد أولاً (صرف أو تحويل).', v_wallet_balance;
  END IF;
  IF v_pending_payouts > 0 THEN
    RAISE EXCEPTION 'pending_payouts: يوجد % طلب سحب قيد المعالجة. قم بمعالجتها أولاً.', v_pending_payouts;
  END IF;

  -- Delete personal data that has ON DELETE CASCADE to profiles (these are personal
  -- and not financial/legal records):
  -- ai_chat_messages, notifications, community_posts, community_comments,
  -- quiz_attempts, lesson_progress, assignment_submissions, course_favorites,
  -- course_reviews, enrollments, user_blocks, live_attendance, medical_attempts,
  -- community_reports, live_ratings/registrations, ai_usage, instructor_applications
  -- These CASCADE automatically when we delete from auth.users (see FK rules).

  -- Anonymize profile PII
  UPDATE public.profiles SET
    full_name = 'مستخدم محذوف',
    phone = NULL,
    email = NULL,
    avatar_url = NULL,
    bio = NULL,
    account_status = 'archived',
    status_reason = COALESCE(p_reason, 'تم حذف الحساب مع الاحتفاظ بالسجلات'),
    suspension_reason = COALESCE(p_reason, 'تم حذف الحساب مع الاحتفاظ بالسجلات'),
    archived_at = now(),
    archived_by = v_actor,
    archive_reason = p_reason,
    updated_at = now()
  WHERE id = p_user_id;

  -- Remove instructor wallet record (balance is 0 at this point)
  DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;

  -- Remove staff membership if any (will CASCADE from profiles if FK says so, but be explicit)
  DELETE FROM public.staff_members WHERE user_id = p_user_id;

  -- Write audit BEFORE deleting auth
  PERFORM public.write_audit('user_anonymized', 'auth.users', p_user_id::text, v_actor,
    jsonb_build_object('role', v_role, 'name', v_name, 'reason', p_reason));

  -- Delete auth.users entry (this triggers CASCADE for personal data tables)
  DELETE FROM auth.users WHERE id = p_user_id;

  RETURN jsonb_build_object(
    'success', true,
    'user_id', p_user_id,
    'action', 'anonymized',
    'message', 'تمت أرشفة الحساب وحذف البيانات الشخصية مع الاحتفاظ بالسجلات المالية والتعليمية'
  );
END;
$function$;

-- 5) admin_transfer_instructor_courses already exists (we keep it).
--    But we enhance admin_get_user_dependencies to return more structured info.

-- Re-create admin_get_user_dependencies with richer categorization
CREATE OR REPLACE FUNCTION public.admin_get_user_dependencies(p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
DECLARE
  v_role text;
  v_has_wallet boolean := false;
  v_wallet_balance numeric := 0;
  v_pending_payouts int := 0;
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
      SELECT COALESCE(balance,0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts FROM public.payout_requests
     WHERE instructor_id = p_user_id AND status IN ('pending','processing');
  END IF;

  v_result := jsonb_build_object(
    'user_id', p_user_id,
    'role', v_role,

    -- Critical blockers: these PREVENT hard delete (NO ACTION FKs + financial)
    -- The UI must offer archive or transfer for these.
    'blocking_critical', jsonb_build_object(
      'courses',               (SELECT COUNT(*) FROM public.courses WHERE instructor_id = p_user_id),
      'certificates',          (SELECT COUNT(*) FROM public.certificates WHERE student_id = p_user_id),
      'payment_orders',        (SELECT COUNT(*) FROM public.payment_orders WHERE student_id = p_user_id),
      'payout_requests',       (SELECT COUNT(*) FROM public.payout_requests WHERE instructor_id = p_user_id),
      'wallet_transactions',   (SELECT COUNT(*) FROM public.wallet_transactions WHERE instructor_id = p_user_id),
      'library_purchases',     (SELECT COUNT(*) FROM public.library_purchases WHERE user_id = p_user_id),
      'live_sessions_as_instructor', (SELECT COUNT(*) FROM public.live_sessions WHERE instructor_id = p_user_id),
      'has_instructor_wallet', v_has_wallet,
      'wallet_balance',        v_wallet_balance,
      'pending_payouts',       v_pending_payouts
    ),

    -- These CASCADE on delete — they are personal data, safe to remove.
    'personal_data_cascade', jsonb_build_object(
      'enrollments',              (SELECT COUNT(*) FROM public.enrollments WHERE student_id = p_user_id),
      'quiz_attempts',            (SELECT COUNT(*) FROM public.quiz_attempts WHERE student_id = p_user_id),
      'lesson_progress',          (SELECT COUNT(*) FROM public.lesson_progress WHERE student_id = p_user_id),
      'assignment_submissions',   (SELECT COUNT(*) FROM public.assignment_submissions WHERE student_id = p_user_id),
      'live_attendance',          (SELECT COUNT(*) FROM public.live_attendance WHERE student_id = p_user_id),
      'course_reviews',           (SELECT COUNT(*) FROM public.course_reviews WHERE student_id = p_user_id),
      'course_favorites',         (SELECT COUNT(*) FROM public.course_favorites WHERE student_id = p_user_id),
      'community_posts',          (SELECT COUNT(*) FROM public.community_posts WHERE author_id = p_user_id),
      'community_comments',       (SELECT COUNT(*) FROM public.community_comments WHERE author_id = p_user_id),
      'notifications',            (SELECT COUNT(*) FROM public.notifications WHERE recipient_id = p_user_id),
      'ai_chat_messages',         (SELECT COUNT(*) FROM public.ai_chat_messages WHERE user_id = p_user_id),
      'blocks_received',          (SELECT COUNT(*) FROM public.user_blocks WHERE blocked_id = p_user_id),
      'blocks_initiated',         (SELECT COUNT(*) FROM public.user_blocks WHERE blocker_id = p_user_id)
    ),

    -- Recommended action: 'hard_delete' | 'archive' | 'transfer_then_delete' | 'transfer_then_archive' | 'settle_financials_first'
    'recommended_action', 'pending',
    'staff_member', (SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id AND is_active = true))
  );

  -- Determine recommended action
  IF v_wallet_balance > 0 OR v_pending_payouts > 0 THEN
    v_result := jsonb_set(v_result, '{recommended_action}', '"settle_financials_first"');
  ELSIF v_role = 'instructor' AND (
       (SELECT COUNT(*) FROM public.courses WHERE instructor_id = p_user_id) > 0
    OR (SELECT COUNT(*) FROM public.live_sessions WHERE instructor_id = p_user_id) > 0
  ) THEN
    -- Can transfer or unassign courses first
    DECLARE
      v_certs int; v_pays int; v_lib int; v_payouts int; v_wtx int;
    BEGIN
      SELECT COUNT(*) INTO v_certs FROM public.certificates WHERE student_id = p_user_id;
      SELECT COUNT(*) INTO v_pays FROM public.payment_orders WHERE student_id = p_user_id;
      SELECT COUNT(*) INTO v_lib FROM public.library_purchases WHERE user_id = p_user_id;
      SELECT COUNT(*) INTO v_payouts FROM public.payout_requests WHERE instructor_id = p_user_id;
      SELECT COUNT(*) INTO v_wtx FROM public.wallet_transactions WHERE instructor_id = p_user_id;
      IF v_certs > 0 OR v_pays > 0 OR v_lib > 0 OR v_payouts > 0 OR v_wtx > 0 THEN
        v_result := jsonb_set(v_result, '{recommended_action}', '"transfer_then_archive"');
      ELSE
        v_result := jsonb_set(v_result, '{recommended_action}', '"transfer_then_delete"');
      END IF;
    END;
  ELSIF v_role = 'student' AND (
       (SELECT COUNT(*) FROM public.certificates WHERE student_id = p_user_id) > 0
    OR (SELECT COUNT(*) FROM public.payment_orders WHERE student_id = p_user_id) > 0
    OR (SELECT COUNT(*) FROM public.library_purchases WHERE user_id = p_user_id) > 0
  ) THEN
    v_result := jsonb_set(v_result, '{recommended_action}', '"archive"');
  ELSIF v_role = 'instructor' AND (
       (SELECT COUNT(*) FROM public.certificates c JOIN public.enrollments e ON c.student_id = e.student_id
          JOIN public.courses co ON e.course_id = co.id WHERE co.instructor_id = p_user_id) > 0
  ) THEN
    -- Instructor has students with certificates in their courses — archive to preserve certs
    v_result := jsonb_set(v_result, '{recommended_action}', '"archive"');
  ELSE
    v_result := jsonb_set(v_result, '{recommended_action}', '"hard_delete"');
  END IF;

  RETURN v_result;
END;
$function$;

-- 6) Rewrite admin_hard_delete_user: perform hard delete only when safe
CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_user_id uuid, p_confirm boolean DEFAULT true)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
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
    RAISE EXCEPTION 'confirmation_required: يجب تأكيد الحذف صراحةً عبر p_confirm=true';
  END IF;

  SELECT role, full_name, account_status INTO v_role, v_name, v_status
    FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  -- Count blockers (NO ACTION FKs and financial/wallet checks)
  IF v_role = 'instructor' THEN
    SELECT COUNT(*) INTO v_courses FROM public.courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_live FROM public.live_sessions WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_payouts FROM public.payout_requests WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_wallet_tx FROM public.wallet_transactions WHERE instructor_id = p_user_id;
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(balance,0) INTO v_wallet_balance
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

  -- Build blocker messages
  IF v_courses > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_courses::text || ' دورة/دورات. انقلها أو ألغِ إسنادها أولاً, أو استخدم الأرشفة.');
  END IF;
  IF v_live > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_live::text || ' جلسة مباشرة. انقلها أو ألغِ إسنادها أولاً.');
  END IF;
  IF v_certs > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_certs::text || ' شهادة إتمام. استخدم الأرشفة للحفاظ على الشهادات.');
  END IF;
  IF v_payments > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_payments::text || ' أمر دفع/اشتراك. استخدم الأرشفة للحفاظ على السجلات المالية.');
  END IF;
  IF v_library > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_library::text || ' عملية شراء محتوى. استخدم الأرشفة.');
  END IF;
  IF v_payouts > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_payouts::text || ' طلب سحب أرباح.');
  END IF;
  IF v_wallet_tx > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_wallet_tx::text || ' معاملة مالية في المحفظة.');
  END IF;
  IF v_wallet_balance > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه رصيد ' || v_wallet_balance::text || ' في محفظة الأرباح. قم بتسوية الرصيد أولاً.');
  END IF;
  IF v_pending_payouts > 0 THEN
    v_blockers := array_append(v_blockers, 'لديه ' || v_pending_payouts::text || ' طلب سحب قيد المعالجة.');
  END IF;
  IF v_has_wallet AND v_wallet_balance = 0 AND v_payouts = 0 AND v_wallet_tx = 0 THEN
    -- Empty wallet is not a blocker; we'll delete it below
  END IF;
  IF v_has_staff THEN
    v_blockers := array_append(v_blockers, 'الحساب عضو في فريق العمل. قم بإنهاء صلاحياته أولاً.');
  END IF;

  IF array_length(v_blockers, 1) IS NOT NULL THEN
    RAISE EXCEPTION 'blocked_by_relations: %', array_to_string(v_blockers, ' | ');
  END IF;

  -- SAFE TO HARD DELETE:
  -- Remove empty wallet if present
  DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;
  -- Remove staff membership if inactive
  DELETE FROM public.staff_members WHERE user_id = p_user_id;

  PERFORM public.write_audit('user_hard_delete', 'auth.users', p_user_id::text, v_actor,
    jsonb_build_object('role', v_role, 'name', v_name, 'status', v_status, 'confirm', p_confirm));

  -- Delete auth.user; CASCADE will clean up personal data (chats, progress, enrollments, etc.)
  -- Records with NO ACTION FKs (certs, payments, courses, library, payouts, wallet) were already empty.
  DELETE FROM auth.users WHERE id = p_user_id;

  RETURN jsonb_build_object(
    'success', true,
    'user_id', p_user_id,
    'action', 'hard_deleted',
    'message', 'تم حذف الحساب نهائياً وجميع بياناته الشخصية'
  );
END;
$function$;

-- 7) Ensure permissions are granted for all new/updated functions
GRANT EXECUTE ON FUNCTION public.admin_anonymize_user(uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_unassign_instructor_content(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_get_user_dependencies(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid, boolean) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';

-- Legacy alias: admin_archive_user(p_user_id, p_reason) now calls admin_anonymize_user
-- so any existing client code continues to work with the new safe behavior.
CREATE OR REPLACE FUNCTION public.admin_archive_user(p_user_id uuid, p_reason text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
BEGIN
  -- Forward to the new anonymize function
  RETURN public.admin_anonymize_user(p_user_id, p_reason);
END;
$function$;
GRANT EXECUTE ON FUNCTION public.admin_archive_user(uuid, text) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
