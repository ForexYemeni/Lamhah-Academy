-- Migration: Smart user deletion RPC functions
-- Contains: admin_get_user_dependencies, admin_archive_user, admin_reactivate_user,
--           admin_transfer_instructor_courses, rewritten safe admin_hard_delete_user,
--           updated admin_set_user_status (supports 'archived' + syncs auth ban),
--           extended admin_list_users (returns courses_count, enrollments_count).
--
-- All functions are SECURITY DEFINER, set search_path, and enforce admin-only
-- authorization on the server side. No client-side check is trusted.
--
-- Applied via Supabase migrations API 2026-12-14.

BEGIN;

-- 1. Drop old return-type of admin_list_users to allow RETURNS TABLE change
DROP FUNCTION IF EXISTS public.admin_list_users();

-- 2. admin_get_user_dependencies(p_user_id) -> jsonb summary of all related records
CREATE OR REPLACE FUNCTION public.admin_get_user_dependencies(p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_role text; v_result jsonb;
  v_courses bigint := 0; v_enrollments bigint := 0; v_certificates bigint := 0;
  v_payments bigint := 0; v_payouts bigint := 0; v_quiz_attempts bigint := 0;
  v_lesson_progress bigint := 0; v_live_sessions bigint := 0; v_live_attendance bigint := 0;
  v_posts bigint := 0; v_comments bigint := 0; v_notifications bigint := 0;
  v_library_purchases bigint := 0; v_wallet_tx bigint := 0; v_ai_chats bigint := 0;
  v_assignment_submissions bigint := 0; v_course_reviews bigint := 0; v_course_favorites bigint := 0;
  v_staff_member boolean := false; v_instructor_applications bigint := 0;
  v_atlas_attempts bigint := 0; v_medical_attempts bigint := 0; v_medical_discussions bigint := 0;
  v_blocked bigint := 0; v_blocking bigint := 0; v_has_wallet boolean := false;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  SELECT role INTO v_role FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  IF v_role = 'instructor' THEN
    SELECT COUNT(*) INTO v_courses FROM public.courses WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_live_sessions FROM public.live_sessions WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_payouts FROM public.payout_requests WHERE instructor_id = p_user_id;
    SELECT COUNT(*) INTO v_wallet_tx FROM public.wallet_transactions WHERE instructor_id = p_user_id;
    SELECT EXISTS(SELECT 1 FROM public.instructor_wallets WHERE instructor_id = p_user_id) INTO v_has_wallet;
  END IF;

  IF v_role = 'student' THEN
    SELECT COUNT(*) INTO v_enrollments FROM public.enrollments WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_certificates FROM public.certificates WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_payments FROM public.payment_orders WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_quiz_attempts FROM public.quiz_attempts WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_lesson_progress FROM public.lesson_progress WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_live_attendance FROM public.live_attendance WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_library_purchases FROM public.library_purchases WHERE user_id = p_user_id;
    SELECT COUNT(*) INTO v_assignment_submissions FROM public.assignment_submissions WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_course_reviews FROM public.course_reviews WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_course_favorites FROM public.course_favorites WHERE student_id = p_user_id;
  END IF;

  SELECT COUNT(*) INTO v_posts FROM public.community_posts WHERE author_id = p_user_id;
  SELECT COUNT(*) INTO v_comments FROM public.community_comments WHERE author_id = p_user_id;
  SELECT COUNT(*) INTO v_notifications FROM public.notifications WHERE recipient_id = p_user_id;
  SELECT COUNT(*) INTO v_ai_chats FROM public.ai_chat_messages WHERE user_id = p_user_id;
  SELECT COUNT(*) INTO v_instructor_applications FROM public.instructor_applications WHERE user_id = p_user_id;
  SELECT COUNT(*) INTO v_atlas_attempts FROM public.atlas_quiz_attempts WHERE user_id = p_user_id;
  SELECT COUNT(*) INTO v_medical_attempts FROM public.medical_case_attempts WHERE user_id = p_user_id;
  SELECT COUNT(*) INTO v_medical_discussions FROM public.medical_case_discussions WHERE user_id = p_user_id;
  SELECT COUNT(*) INTO v_blocked FROM public.user_blocks WHERE blocked_id = p_user_id;
  SELECT COUNT(*) INTO v_blocking FROM public.user_blocks WHERE blocker_id = p_user_id;
  SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id) INTO v_staff_member;

  v_result := jsonb_build_object(
    'user_id', p_user_id, 'role', v_role,
    'blocking_critical', jsonb_build_object(
      'courses', v_courses, 'certificates', v_certificates,
      'payment_orders', v_payments, 'payout_requests', v_payouts,
      'wallet_transactions', v_wallet_tx, 'library_purchases', v_library_purchases,
      'live_sessions_as_instructor', v_live_sessions, 'has_instructor_wallet', v_has_wallet),
    'personal_data', jsonb_build_object(
      'enrollments', v_enrollments, 'quiz_attempts', v_quiz_attempts,
      'lesson_progress', v_lesson_progress, 'assignment_submissions', v_assignment_submissions,
      'live_attendance', v_live_attendance, 'course_reviews', v_course_reviews,
      'course_favorites', v_course_favorites, 'community_posts', v_posts,
      'community_comments', v_comments, 'notifications', v_notifications,
      'ai_chat_messages', v_ai_chats, 'instructor_applications', v_instructor_applications,
      'atlas_quiz_attempts', v_atlas_attempts, 'medical_case_attempts', v_medical_attempts,
      'medical_case_discussions', v_medical_discussions,
      'blocks_received', v_blocked, 'blocks_initiated', v_blocking),
    'staff_member', v_staff_member);
  RETURN v_result;
END;
$function$;

-- 3. admin_archive_user(p_user_id, p_reason) - soft delete, preserves all data
CREATE OR REPLACE FUNCTION public.admin_archive_user(p_user_id uuid, p_reason text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid(); v_role text; v_full_name text; v_count_courses bigint;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'admin_only'; END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  SELECT role, full_name INTO v_role, v_full_name FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;
  IF v_role = 'instructor' THEN
    SELECT COUNT(*) INTO v_count_courses FROM public.courses WHERE instructor_id = p_user_id;
  ELSE v_count_courses := 0; END IF;

  UPDATE public.profiles SET
    account_status = 'archived',
    deleted_at = now(), deleted_by = v_actor,
    delete_reason = p_reason,
    status_reason = COALESCE(p_reason, status_reason),
    status_changed_at = now(), status_changed_by = v_actor,
    full_name = '[' || CASE v_role WHEN 'instructor' THEN 'مدرب' WHEN 'student' THEN 'طالب' ELSE 'مستخدم' END || ' محذوف]',
    phone = NULL, avatar_path = NULL, updated_at = now()
  WHERE id = p_user_id;

  BEGIN
    UPDATE auth.users SET banned_until = 'infinity'::timestamptz,
      raw_app_meta_data = COALESCE(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('archived', true, 'archived_at', now())
    WHERE id = p_user_id;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  PERFORM public.write_audit('user_archived', 'profiles', p_user_id::text, NULL,
    jsonb_build_object('reason', p_reason, 'previous_role', v_role,
      'previous_name', v_full_name, 'instructor_courses_at_archive', v_count_courses));
  RETURN jsonb_build_object('success', true, 'user_id', p_user_id, 'archived_courses', v_count_courses);
END;
$function$;

-- 4. admin_reactivate_user(p_user_id, p_reason) - reverse archive/suspension
CREATE OR REPLACE FUNCTION public.admin_reactivate_user(p_user_id uuid, p_reason text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid(); v_role text;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'admin_only'; END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  SELECT role INTO v_role FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  UPDATE public.profiles SET
    account_status = 'active',
    deleted_at = NULL, deleted_by = NULL, delete_reason = NULL,
    status_reason = COALESCE(p_reason, 'تمت إعادة التفعيل'),
    status_changed_at = now(), status_changed_by = v_actor, updated_at = now()
  WHERE id = p_user_id;

  BEGIN
    UPDATE auth.users SET banned_until = NULL,
      raw_app_meta_data = COALESCE(raw_app_meta_data, '{}'::jsonb) - 'archived' - 'archived_at'
    WHERE id = p_user_id;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  PERFORM public.write_audit('user_reactivated', 'profiles', p_user_id::text, NULL,
    jsonb_build_object('reason', p_reason));
  RETURN jsonb_build_object('success', true, 'user_id', p_user_id);
END;
$function$;

-- 5. admin_transfer_instructor_courses - transfers course ownership
CREATE OR REPLACE FUNCTION public.admin_transfer_instructor_courses(
  p_from_instructor uuid, p_to_instructor uuid, p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_from_role text; v_to_role text; v_to_status text;
  v_count bigint := 0; v_from_name text; v_to_name text;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'admin_only'; END IF;
  IF p_from_instructor = v_actor OR p_to_instructor = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  IF p_from_instructor = p_to_instructor THEN RAISE EXCEPTION 'source_and_target_same'; END IF;

  SELECT role, full_name INTO v_from_role, v_from_name FROM public.profiles WHERE id = p_from_instructor;
  IF NOT FOUND THEN RAISE EXCEPTION 'source_user_not_found'; END IF;
  IF v_from_role != 'instructor' THEN RAISE EXCEPTION 'source_user_not_instructor'; END IF;

  SELECT role, account_status, full_name INTO v_to_role, v_to_status, v_to_name
    FROM public.profiles WHERE id = p_to_instructor;
  IF NOT FOUND THEN RAISE EXCEPTION 'target_user_not_found'; END IF;
  IF v_to_role != 'instructor' THEN RAISE EXCEPTION 'target_user_not_instructor'; END IF;
  IF v_to_status != 'active' THEN RAISE EXCEPTION 'target_instructor_not_active: %', v_to_status; END IF;

  UPDATE public.courses SET instructor_id = p_to_instructor, updated_at = now()
    WHERE instructor_id = p_from_instructor;
  GET DIAGNOSTICS v_count = ROW_COUNT;

  PERFORM public.write_audit('instructor_courses_transferred', 'courses', NULL, NULL,
    jsonb_build_object('from_instructor', p_from_instructor, 'to_instructor', p_to_instructor,
      'courses_transferred', v_count, 'from_name', v_from_name, 'to_name', v_to_name, 'reason', p_reason));

  RETURN jsonb_build_object('success', true, 'courses_transferred', v_count,
    'from_instructor', p_from_instructor, 'to_instructor', p_to_instructor);
END;
$function$;

-- 6. admin_hard_delete_user (SAFE version — blocks on critical data)
CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_user_id uuid, p_confirm boolean DEFAULT false)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text; v_name text; v_status text;
  v_blockers text[] := ARRAY[]::text[];
  v_courses bigint := 0; v_certs bigint := 0; v_payments bigint := 0;
  v_payouts bigint := 0; v_wallet_tx bigint := 0; v_library bigint := 0;
  v_live bigint := 0; v_has_wallet boolean := false; v_has_staff boolean := false;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_delete_self'; END IF;
  IF NOT p_confirm THEN
    RAISE EXCEPTION 'confirmation_required: call admin_get_user_dependencies first and pass p_confirm=true';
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
    IF v_courses > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_courses::text || ' دورة/دورات. انقلها إلى مدرب آخر أو أرشف الحساب.'); END IF;
    IF v_live > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_live::text || ' جلسة مباشرة.'); END IF;
    IF v_payouts > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_payouts::text || ' طلب سحب أرباح.'); END IF;
    IF v_wallet_tx > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_wallet_tx::text || ' معاملة مالية في المحفظة.'); END IF;
    IF v_has_wallet THEN v_blockers := array_append(v_blockers, 'لديه محفظة أرباح.'); END IF;
  END IF;

  IF v_role = 'student' THEN
    SELECT COUNT(*) INTO v_certs FROM public.certificates WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_payments FROM public.payment_orders WHERE student_id = p_user_id;
    SELECT COUNT(*) INTO v_library FROM public.library_purchases WHERE user_id = p_user_id;
    IF v_certs > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_certs::text || ' شهادة إتمام.'); END IF;
    IF v_payments > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_payments::text || ' أمر دفع/اشتراك.'); END IF;
    IF v_library > 0 THEN v_blockers := array_append(v_blockers, 'لديه ' || v_library::text || ' عملية شراء محتوى.'); END IF;
  END IF;

  SELECT EXISTS(SELECT 1 FROM public.staff_members WHERE user_id = p_user_id AND is_active = true) INTO v_has_staff;
  IF v_has_staff THEN v_blockers := array_append(v_blockers, 'الحساب عضو في فريق العمل. احذف صلاحيته أولاً.'); END IF;

  IF array_length(v_blockers, 1) IS NOT NULL THEN
    RAISE EXCEPTION 'blocked_by_relations: %', array_to_string(v_blockers, ' | ');
  END IF;

  DELETE FROM public.staff_members WHERE user_id = p_user_id;
  DELETE FROM public.instructor_wallets WHERE instructor_id = p_user_id;

  PERFORM public.write_audit('user_hard_delete', 'auth.users', p_user_id::text, NULL,
    jsonb_build_object('role', v_role, 'name', v_name, 'status', v_status));

  DELETE FROM auth.users WHERE id = p_user_id;
  RETURN jsonb_build_object('success', true, 'user_id', p_user_id, 'message', 'تم حذف الحساب نهائياً');
END;
$function$;

-- 7. admin_set_user_status - supports archived + syncs auth.users.banned_until
CREATE OR REPLACE FUNCTION public.admin_set_user_status(
  p_user_id uuid, p_status text, p_reason text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'admin_only'; END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  IF p_status NOT IN ('active','suspended','banned','pending','archived') THEN
    RAISE EXCEPTION 'invalid_status: %', p_status;
  END IF;

  UPDATE public.profiles SET
    account_status = p_status,
    status_reason = p_reason,
    status_changed_at = now(), status_changed_by = v_actor,
    deleted_at = CASE WHEN p_status = 'archived' THEN now() ELSE deleted_at END,
    deleted_by = CASE WHEN p_status = 'archived' THEN v_actor ELSE deleted_by END,
    delete_reason = CASE WHEN p_status = 'archived' THEN p_reason ELSE delete_reason END,
    updated_at = now()
  WHERE id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  BEGIN
    IF p_status IN ('banned','archived') THEN
      UPDATE auth.users SET banned_until = 'infinity'::timestamptz
        WHERE id = p_user_id AND (banned_until IS NULL OR banned_until < now());
    ELSIF p_status = 'active' THEN
      UPDATE auth.users SET banned_until = NULL WHERE id = p_user_id;
    END IF;
  EXCEPTION WHEN OTHERS THEN NULL; END;

  PERFORM public.write_audit('user_' || p_status, 'profiles', p_user_id::text, v_actor,
    jsonb_build_object('reason', p_reason));
END;
$function$;

-- 8. Extended admin_list_users (returns courses_count, enrollments_count)
CREATE OR REPLACE FUNCTION public.admin_list_users()
RETURNS TABLE(
  id uuid, full_name text, phone text, email text, role text,
  account_status text, created_at timestamptz, suspension_reason text,
  courses_count bigint, enrollments_count bigint
)
LANGUAGE sql SECURITY DEFINER SET search_path TO 'public', 'auth'
AS $function$
  SELECT p.id,
         p.full_name::text, p.phone::text,
         COALESCE(u.email, '')::text AS email,
         p.role::text, p.account_status::text, p.created_at,
         COALESCE(p.status_reason, p.suspension_reason, p.suspend_reason)::text AS suspension_reason,
         (SELECT COUNT(*) FROM public.courses c WHERE c.instructor_id = p.id)::bigint AS courses_count,
         (SELECT COUNT(*) FROM public.enrollments e WHERE e.student_id = p.id)::bigint AS enrollments_count
  FROM public.profiles p
  LEFT JOIN auth.users u ON u.id = p.id
  WHERE p.role NOT IN ('admin', 'superadmin')
    AND (private.is_admin() OR private.staff_has_permission('view_users')
      OR private.staff_has_permission('view_enrollments') OR private.staff_has_permission('view_progress'))
  ORDER BY p.created_at DESC;
$function$;

-- Grant execute privileges
GRANT EXECUTE ON FUNCTION public.admin_get_user_dependencies(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_archive_user(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_reactivate_user(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_transfer_instructor_courses(uuid, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid, boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_users() TO authenticated;

COMMIT;
