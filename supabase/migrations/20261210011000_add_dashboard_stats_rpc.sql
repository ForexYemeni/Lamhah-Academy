CREATE OR REPLACE FUNCTION public.get_dashboard_stats()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_role text;
  v_res jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RETURN '{}'::jsonb;
  END IF;

  SELECT role INTO v_role FROM public.profiles WHERE id = v_uid;

  IF v_role = 'admin' THEN
    SELECT jsonb_build_object(
      'role', 'admin',
      'total_users', (SELECT count(*) FROM public.profiles),
      'total_instructors', (SELECT count(*) FROM public.profiles WHERE role = 'instructor'),
      'published_courses', (SELECT count(*) FROM public.courses WHERE status = 'published'),
      'pending_courses', (SELECT count(*) FROM public.courses WHERE status = 'pending_review'),
      'pending_applications', (SELECT count(*) FROM public.instructor_applications WHERE status = 'pending'),
      'pending_payments', (SELECT count(*) FROM public.payment_orders WHERE status IN ('pending', 'under_review')),
      'pending_payouts', (SELECT count(*) FROM public.payout_requests WHERE status = 'pending'),
      'total_revenue', coalesce((SELECT sum(amount) FROM public.payment_orders WHERE status = 'paid'), 0)
    ) INTO v_res;
  ELSIF v_role = 'instructor' THEN
    SELECT jsonb_build_object(
      'role', 'instructor',
      'my_courses', (SELECT count(*) FROM public.courses WHERE instructor_id = v_uid),
      'published_courses', (SELECT count(*) FROM public.courses WHERE instructor_id = v_uid AND status = 'published'),
      'total_students', (
        SELECT count(*)
        FROM public.enrollments e
        JOIN public.courses c ON c.id = e.course_id
        WHERE c.instructor_id = v_uid AND e.status IN ('active', 'completed')
      ),
      'available_balance', coalesce((SELECT available_balance FROM public.instructor_wallets WHERE instructor_id = v_uid), 0),
      'pending_balance', coalesce((SELECT pending_balance FROM public.instructor_wallets WHERE instructor_id = v_uid), 0),
      'total_earned', coalesce((SELECT total_earned FROM public.instructor_wallets WHERE instructor_id = v_uid), 0)
    ) INTO v_res;
  ELSE
    SELECT jsonb_build_object(
      'role', 'student',
      'enrolled_courses', (SELECT count(*) FROM public.enrollments WHERE student_id = v_uid AND status IN ('active', 'completed')),
      'completed_lessons', (SELECT count(*) FROM public.lesson_progress WHERE student_id = v_uid AND completed = true),
      'certificates_count', (SELECT count(*) FROM public.certificates WHERE student_id = v_uid),
      'passed_quizzes', (SELECT count(DISTINCT quiz_id) FROM public.quiz_attempts WHERE student_id = v_uid AND passed = true)
    ) INTO v_res;
  END IF;

  RETURN v_res;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_dashboard_stats() TO authenticated;
NOTIFY pgrst, 'reload schema';
