/*
  Migration v5: Force-Cascade User Deletion
  =========================================
  Replaces admin_hard_delete_user with a cascading variant that can delete
  test/dummy users together with all dependent records in a single atomic
  transaction. Explicit p_cascade=true opt-in is required.

  Security:
    - private.is_admin() / staff_has_permission('manage_users') gate inside SECURITY DEFINER
    - Self-delete blocked
    - Last admin account cannot be deleted
    - p_confirm AND p_cascade both required for destructive path
    - Default mode (p_cascade=false) raises blocked_by_relations with Arabic description

  Deletes in cascade mode:
    - Community content (reports, likes, reposts), user_blocks, AI chat, notifications
    - For students: payment_orders, library_purchases, certificates, enrollments (→ lesson_progress),
      live registrations/attendance/ratings, assignment_submissions, favorites/reviews,
      quiz sessions/attempts, atlas/medical attempts & discussions
    - For instructors: enrollments/payment_orders in their courses, live_attendance/
      registrations/ratings → live_sessions, live_permissions, instructor_wallets,
      payout_requests, wallet_transactions, then courses themselves (which cascade to
      sections, lessons, quizzes, questions, attempts, sessions, assignments, certificates,
      favorites, reviews)
    - instructor_applications, community_memberships, AI usage/subscriptions, staff_members
    - Audit log entry, then DELETE FROM auth.users (CASCADE to profiles and everything else)
*/

DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid, boolean);

CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(
  p_user_id uuid,
  p_confirm boolean DEFAULT false,
  p_cascade boolean DEFAULT false
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text; v_name text; v_status text;
  v_courses bigint := 0; v_certs bigint := 0; v_payments bigint := 0;
  v_payouts bigint := 0; v_wallet_tx bigint := 0; v_library bigint := 0;
  v_live bigint := 0; v_enrollments bigint := 0; v_quiz_attempts bigint := 0;
  v_lesson_progress bigint := 0; v_community_posts bigint := 0;
  v_community_comments bigint := 0; v_notifications bigint := 0;
  v_blocks bigint := 0; v_ai_messages bigint := 0;
  v_has_wallet boolean := false; v_has_staff boolean := false;
  v_wallet_balance numeric := 0; v_pending_payouts int := 0;
  v_course_ids uuid[];
BEGIN
  -- ===== AUTHENTICATION & AUTHORIZATION =====
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_delete_self'; END IF;
  IF p_confirm IS NOT TRUE THEN RAISE EXCEPTION 'confirmation_required'; END IF;

  SELECT role, full_name, account_status INTO v_role, v_name, v_status
  FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  IF v_role IN ('admin','superadmin') THEN
    IF (SELECT COUNT(*) FROM public.profiles WHERE role IN ('admin','superadmin') AND account_status='active') <= 1 THEN
      RAISE EXCEPTION 'cannot_delete_last_admin';
    END IF;
  END IF;

  -- ===== COUNT DEPENDENCIES =====
  IF v_role = 'instructor' THEN
    SELECT COALESCE(array_agg(id), ARRAY[]::uuid[]) INTO v_course_ids
      FROM public.courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_courses FROM public.courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_live FROM public.live_sessions WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_payouts FROM public.payout_requests WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_wallet_tx FROM public.wallet_transactions WHERE instructor_id = p_user_id;
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
    IF v_has_wallet THEN
      SELECT COALESCE(available_balance,0) INTO v_wallet_balance
        FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    END IF;
    SELECT COUNT(*) INTO v_pending_payouts
      FROM public.payout_requests WHERE instructor_id = p_user_id AND status IN ('pending','processing');
    SELECT COUNT(*) INTO v_enrollments FROM public.enrollments
      WHERE course_id IN (SELECT id FROM public.courses WHERE instructor_id = p_user_id);
  END IF;

  IF v_role = 'student' THEN
    SELECT COUNT(*) INTO v_certs FROM public.certificates WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_payments FROM public.payment_orders WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_library FROM public.library_purchases WHERE user_id = p_user_id;
    SELECT COUNT(*) INTO v_enrollments FROM public.enrollments WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_quiz_attempts FROM public.quiz_attempts WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_lesson_progress FROM public.lesson_progress WHERE student_id = p_user_id;
  END IF;

  SELECT COUNT(*) INTO v_community_posts FROM public.community_posts WHERE author_id = p_user_id;
  SELECT COUNT(*) INTO v_community_comments FROM public.community_comments WHERE author_id = p_user_id;
  SELECT COUNT(*) INTO v_notifications FROM public.notifications WHERE recipient_id = p_user_id;
  SELECT COUNT(*) INTO v_blocks FROM public.user_blocks WHERE blocker_id = p_user_id OR blocked_id = p_user_id;
  SELECT COUNT(*) INTO v_ai_messages FROM public.ai_chat_messages WHERE user_id = p_user_id;
  SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id AND is_active = true) INTO v_has_staff;

  -- ===== BLOCKING MODE (default): report blockers in Arabic =====
  IF p_cascade IS NOT TRUE THEN
    DECLARE v_blockers text[] := ARRAY[]::text[];
    BEGIN
      IF v_courses > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_courses::text||' دورة. استخدم Cascading لحذفها أو انقلها أولاً.'); END IF;
      IF v_live > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_live::text||' جلسة مباشرة.'); END IF;
      IF v_certs > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_certs::text||' شهادة.'); END IF;
      IF v_payments > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_payments::text||' أمر دفع.'); END IF;
      IF v_library > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_library::text||' شراء مكتبة.'); END IF;
      IF v_payouts > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_payouts::text||' طلب سحب.'); END IF;
      IF v_wallet_tx > 0 THEN v_blockers := array_append(v_blockers, 'لديه '||v_wallet_tx::text||' معاملة مالية.'); END IF;
      IF v_wallet_balance > 0 THEN v_blockers := array_append(v_blockers, 'رصيد محفظة '||v_wallet_balance::text||'.'); END IF;
      IF v_pending_payouts > 0 THEN v_blockers := array_append(v_blockers, v_pending_payouts::text||' سحب قيد المعالجة.'); END IF;
      IF v_has_staff THEN v_blockers := array_append(v_blockers,'عضو فريق العمل.'); END IF;
      IF array_length(v_blockers,1) IS NOT NULL THEN
        RAISE EXCEPTION 'blocked_by_relations: %', array_to_string(v_blockers, ' | ');
      END IF;
    END;
  END IF;

  -- ===== FORCE CASCADE DELETE MODE (atomic) =====
  DELETE FROM public.community_reports WHERE reporter_id = p_user_id;
  DELETE FROM public.community_likes WHERE user_id = p_user_id;
  DELETE FROM public.community_reposts WHERE user_id = p_user_id;
  DELETE FROM public.user_blocks WHERE blocker_id = p_user_id OR blocked_id = p_user_id;
  DELETE FROM public.ai_chat_messages WHERE user_id = p_user_id;
  DELETE FROM public.notifications WHERE recipient_id = p_user_id;

  IF v_role = 'student' THEN
    DELETE FROM public.payment_orders WHERE student_id = p_user_id;
    DELETE FROM public.library_purchases WHERE user_id = p_user_id;
    DELETE FROM public.certificates WHERE student_id = p_user_id;
    DELETE FROM public.enrollments WHERE student_id = p_user_id;
    DELETE FROM public.live_registrations WHERE student_id = p_user_id;
    DELETE FROM public.live_attendance WHERE student_id = p_user_id;
    DELETE FROM public.live_ratings WHERE student_id = p_user_id;
    DELETE FROM public.assignment_submissions WHERE student_id = p_user_id;
    DELETE FROM public.course_favorites WHERE student_id = p_user_id;
    DELETE FROM public.course_reviews WHERE student_id = p_user_id;
    DELETE FROM public.quiz_sessions WHERE student_id = p_user_id;
    DELETE FROM public.quiz_attempts WHERE student_id = p_user_id;
    DELETE FROM public.atlas_quiz_attempts WHERE user_id = p_user_id;
    DELETE FROM public.medical_case_attempts WHERE user_id = p_user_id;
    DELETE FROM public.medical_case_discussions WHERE user_id = p_user_id;
  END IF;

  IF v_role = 'instructor' THEN
    DELETE FROM public.enrollments WHERE course_id IN (SELECT id FROM public.courses WHERE instructor_id = p_user_id);
    DELETE FROM public.payment_orders WHERE course_id IN (SELECT id FROM public.courses WHERE instructor_id = p_user_id);
    DELETE FROM public.wallet_transactions WHERE course_id IN (SELECT id FROM public.courses WHERE instructor_id = p_user_id) AND instructor_id != p_user_id;
    DELETE FROM public.live_attendance WHERE session_id IN (SELECT id FROM public.live_sessions WHERE instructor_id = p_user_id);
    DELETE FROM public.live_registrations WHERE session_id IN (SELECT id FROM public.live_sessions WHERE instructor_id = p_user_id);
    DELETE FROM public.live_ratings WHERE session_id IN (SELECT id FROM public.live_sessions WHERE instructor_id = p_user_id);
    DELETE FROM public.live_sessions WHERE instructor_id = p_user_id;
    DELETE FROM public.live_permissions WHERE user_id = p_user_id;
    DELETE FROM public.wallet_transactions WHERE instructor_id = p_user_id;
    DELETE FROM public.payout_requests WHERE instructor_id = p_user_id;
    DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;
    DELETE FROM public.courses WHERE instructor_id = p_user_id;
  END IF;

  DELETE FROM public.instructor_applications WHERE user_id = p_user_id;
  DELETE FROM public.community_memberships WHERE user_id = p_user_id;
  DELETE FROM public.ai_daily_usage WHERE user_id = p_user_id;
  DELETE FROM public.ai_subscriptions WHERE user_id = p_user_id;
  DELETE FROM public.ai_usage_log WHERE user_id = p_user_id;
  DELETE FROM public.staff_members WHERE user_id = p_user_id;

  PERFORM public.write_audit('user_hard_deleted_cascade','auth.users',p_user_id::text,p_user_id,
    jsonb_build_object('role',v_role,'name',v_name,'cascade_mode',true,
      'counts',jsonb_build_object(
        'courses',v_courses,'enrollments',v_enrollments,'quiz_attempts',v_quiz_attempts,
        'certificates',v_certs,'payments',v_payments,'payouts',v_payouts,
        'wallet_transactions',v_wallet_tx,'library_purchases',v_library,
        'live_sessions',v_live,'wallet_balance',v_wallet_balance)));

  DELETE FROM auth.users WHERE id = p_user_id;

  RETURN jsonb_build_object(
    'success',true,'user_id',p_user_id,'action','hard_deleted_cascade','role',v_role,
    'message','تم حذف الحساب وجميع بياناته المرتبطة نهائياً',
    'deleted_counts',jsonb_build_object(
      'courses',v_courses,'enrollments',v_enrollments,'quiz_attempts',v_quiz_attempts,
      'lesson_progress',v_lesson_progress,'certificates',v_certs,'payments',v_payments,
      'payouts',v_payouts,'wallet_transactions',v_wallet_tx,'library_purchases',v_library,
      'live_sessions',v_live,'wallet_balance_removed',v_wallet_balance));
END;
$function$;

GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid, boolean, boolean) TO authenticated;

-- Enhanced admin_get_user_dependencies with richer counts for the UI
CREATE OR REPLACE FUNCTION public.admin_get_user_dependencies(p_user_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_role text; v_status text; v_name text;
  v_counts jsonb := '{}'::jsonb;
  v_blockers jsonb := '{}'::jsonb;
  v_action text := 'archive';
  v_has_blockers boolean := false;
  v_course_ids uuid[];
  v_enrollments_in_courses bigint := 0;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions';
  END IF;
  SELECT role, account_status, full_name INTO v_role, v_status, v_name
  FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  v_counts := v_counts || jsonb_build_object(
    'notifications', (SELECT COUNT(*) FROM notifications WHERE recipient_id = p_user_id),
    'community_posts', (SELECT COUNT(*) FROM community_posts WHERE author_id = p_user_id),
    'community_comments', (SELECT COUNT(*) FROM community_comments WHERE author_id = p_user_id),
    'ai_chat_messages', (SELECT COUNT(*) FROM ai_chat_messages WHERE user_id = p_user_id),
    'user_blocks', (SELECT COUNT(*) FROM user_blocks WHERE blocker_id = p_user_id OR blocked_id = p_user_id)
  );

  IF v_role = 'student' THEN
    v_counts := v_counts || jsonb_build_object(
      'enrollments', (SELECT COUNT(*) FROM enrollments WHERE student_id = p_user_id),
      'lesson_progress', (SELECT COUNT(*) FROM lesson_progress WHERE student_id = p_user_id),
      'quiz_attempts', (SELECT COUNT(*) FROM quiz_attempts WHERE student_id = p_user_id),
      'quiz_sessions', (SELECT COUNT(*) FROM quiz_sessions WHERE student_id = p_user_id),
      'certificates', (SELECT COUNT(*) FROM certificates WHERE student_id = p_user_id),
      'payment_orders', (SELECT COUNT(*) FROM payment_orders WHERE student_id = p_user_id),
      'library_purchases', (SELECT COUNT(*) FROM library_purchases WHERE user_id = p_user_id),
      'course_favorites', (SELECT COUNT(*) FROM course_favorites WHERE student_id = p_user_id),
      'course_reviews', (SELECT COUNT(*) FROM course_reviews WHERE student_id = p_user_id),
      'assignment_submissions', (SELECT COUNT(*) FROM assignment_submissions WHERE student_id = p_user_id),
      'live_attendance', (SELECT COUNT(*) FROM live_attendance WHERE student_id = p_user_id),
      'live_registrations', (SELECT COUNT(*) FROM live_registrations WHERE student_id = p_user_id)
    );
    v_blockers := v_blockers || jsonb_build_object(
      'certificates', (SELECT COUNT(*) FROM certificates WHERE student_id = p_user_id),
      'payment_orders', (SELECT COUNT(*) FROM payment_orders WHERE student_id = p_user_id),
      'library_purchases', (SELECT COUNT(*) FROM library_purchases WHERE user_id = p_user_id)
    );
  ELSIF v_role = 'instructor' THEN
    SELECT COALESCE(array_agg(id), ARRAY[]::uuid[]) INTO v_course_ids FROM courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_enrollments_in_courses FROM enrollments WHERE course_id = ANY(v_course_ids);
    v_counts := v_counts || jsonb_build_object(
      'courses', (SELECT COUNT(*) FROM courses WHERE instructor_id = p_user_id),
      'live_sessions_as_instructor', (SELECT COUNT(*) FROM live_sessions WHERE instructor_id = p_user_id),
      'enrollments_in_taught_courses', v_enrollments_in_courses,
      'payout_requests', (SELECT COUNT(*) FROM payout_requests WHERE instructor_id = p_user_id),
      'wallet_transactions', (SELECT COUNT(*) FROM wallet_transactions WHERE instructor_id = p_user_id),
      'has_instructor_wallet', EXISTS(SELECT 1 FROM instructor_wallets WHERE instructor_id = p_user_id),
      'wallet_balance', COALESCE((SELECT available_balance FROM instructor_wallets WHERE instructor_id = p_user_id),0),
      'pending_payouts', (SELECT COUNT(*) FROM payout_requests WHERE instructor_id = p_user_id AND status IN ('pending','processing'))
    );
    v_blockers := v_blockers || jsonb_build_object(
      'courses', (SELECT COUNT(*) FROM courses WHERE instructor_id = p_user_id),
      'live_sessions_as_instructor', (SELECT COUNT(*) FROM live_sessions WHERE instructor_id = p_user_id),
      'payout_requests', (SELECT COUNT(*) FROM payout_requests WHERE instructor_id = p_user_id),
      'wallet_transactions', (SELECT COUNT(*) FROM wallet_transactions WHERE instructor_id = p_user_id),
      'wallet_balance', COALESCE((SELECT available_balance FROM instructor_wallets WHERE instructor_id = p_user_id),0),
      'pending_payouts', (SELECT COUNT(*) FROM payout_requests WHERE instructor_id = p_user_id AND status IN ('pending','processing'))
    );
  END IF;

  v_counts := v_counts || jsonb_build_object(
    'staff_member', EXISTS(SELECT 1 FROM staff_members WHERE user_id = p_user_id AND is_active = true)
  );
  v_blockers := v_blockers || jsonb_build_object(
    'staff_member', EXISTS(SELECT 1 FROM staff_members WHERE user_id = p_user_id AND is_active = true)::int
  );

  SELECT INTO v_has_blockers EXISTS(SELECT 1 FROM jsonb_each(v_blockers) WHERE (value::text)::numeric > 0);
  IF v_has_blockers THEN v_action := 'cascade_required'; ELSE v_action := 'hard_delete'; END IF;

  RETURN jsonb_build_object(
    'user_id', p_user_id, 'role', v_role, 'name', v_name, 'account_status', v_status,
    'recommended_action', v_action, 'can_force_delete', true,
    'counts', v_counts, 'blocking_critical', v_blockers
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.admin_get_user_dependencies(uuid) TO authenticated;

NOTIFY pgrst, 'reload schema';

SELECT 'm05_force_cascade_delete_applied' s;
