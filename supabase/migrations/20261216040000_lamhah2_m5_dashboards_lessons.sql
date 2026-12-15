-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M5: Server-side dashboards + content privacy
-- ============================================================================
-- 1. Per-role stats RPCs replace fragile multi-query client aggregation
--    (N+1, silent catches, multi-currency sums). Keys MATCH the current UI:
--      * get_student_dashboard_stats()  → enrolled_courses, completed_courses,
--        completed_lessons, total_lessons, progress_pct, passed_quizzes,
--        total_attempts, certificates_count, completed_course_titles
--      * get_instructor_dashboard_stats() → total_courses, published_courses,
--        pending_courses, total_students, sales_count, sales_amount,
--        avg_rating, rating_count, available_balance, pending_balance,
--        total_earned, pending_payouts, certificates_issued
--      * get_admin_dashboard_stats() → pending_payments, pending_applications,
--        pending_courses, total_users, published_courses, total_revenue,
--        students, instructors, certificates_issued, pending_payouts,
--        total_enrollments
--    These RPCs never aggregate another user's data without role rights.
-- 2. Lesson-content privacy: get_course_content_bundle(p_course_id) returns
--    the curriculum WITHOUT body/storage_path/external_url for visitors
--    (was: lessons.select('*') exposed full content to anyone), and
--    get_lesson_content(p_lesson_id) returns the full lesson only to
--    enrolled students / preview lessons / staff.
--
-- Rollback: docs/sql/rollback_lamhah2.md (section M5).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) Student dashboard (self-scoped)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_student_dashboard_stats()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_res jsonb;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT jsonb_build_object(
    'enrolled_courses', (SELECT count(*) FROM public.enrollments e
                          WHERE e.student_id = v_uid AND e.status IN ('active','completed')),
    'completed_courses', (SELECT count(*) FROM public.enrollments e
                          WHERE e.student_id = v_uid AND e.status = 'completed'),
    'completed_lessons', (SELECT count(*) FROM public.lesson_progress lp
                          WHERE lp.student_id = v_uid AND lp.completed = true),
    'total_lessons', (SELECT count(*) FROM public.lessons l
                      JOIN public.course_sections s ON s.id = l.section_id
                      JOIN public.enrollments e ON e.course_id = s.course_id
                      WHERE e.student_id = v_uid AND e.status IN ('active','completed')),
    'passed_quizzes', (SELECT count(*) FROM public.quiz_attempts qa
                       WHERE qa.student_id = v_uid AND qa.passed = true),
    'total_attempts', (SELECT count(*) FROM public.quiz_attempts qa
                       WHERE qa.student_id = v_uid),
    'certificates_count', (SELECT count(*) FROM public.certificates c
                           WHERE c.student_id = v_uid AND c.status = 'active'),
    'completed_course_titles',
      COALESCE((SELECT jsonb_agg(title) FROM (
          SELECT cs.title FROM public.enrollments e
          JOIN public.courses cs ON cs.id = e.course_id
          WHERE e.student_id = v_uid AND e.status = 'completed'
          ORDER BY cs.title LIMIT 20) t), '[]'::jsonb)
  ) INTO v_res;

  -- progress_pct derived
  v_res := jsonb_set(v_res, '{progress_pct}',
    to_jsonb(CASE
      WHEN COALESCE((v_res->>'total_lessons')::int, 0) > 0
      THEN ((v_res->>'completed_lessons')::int * 100
            / (v_res->>'total_lessons')::int)
      ELSE 0 END));

  RETURN v_res;
END;
$function$;

-- ----------------------------------------------------------------------------
-- 2) Instructor dashboard (own courses only)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_instructor_dashboard_stats()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_res jsonb;
  v_cids uuid[];
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT COALESCE(array_agg(id), ARRAY[]::uuid[]) INTO v_cids
  FROM public.courses WHERE instructor_id = v_uid;

  SELECT jsonb_build_object(
    'total_courses', (SELECT count(*) FROM public.courses WHERE instructor_id = v_uid),
    'published_courses', (SELECT count(*) FROM public.courses
                          WHERE instructor_id = v_uid AND status = 'published'),
    'pending_courses', (SELECT count(*) FROM public.courses
                        WHERE instructor_id = v_uid
                          AND status IS DISTINCT FROM 'published'
                          AND status IS DISTINCT FROM 'archived'),
    'total_students', (SELECT count(DISTINCT e.student_id) FROM public.enrollments e
                       WHERE e.course_id = ANY(v_cids)),
    'sales_count', (SELECT count(*) FROM public.payment_orders o
                    WHERE o.course_id = ANY(v_cids) AND o.status = 'paid'),
    'sales_amount', (SELECT COALESCE(sum(o.amount), 0) FROM public.payment_orders o
                     WHERE o.course_id = ANY(v_cids) AND o.status = 'paid'),
    'avg_rating', (SELECT CASE WHEN count(*) > 0 THEN round(avg(rating)::numeric, 2) ELSE 0 END
                   FROM public.course_reviews WHERE course_id = ANY(v_cids) AND rating > 0),
    'rating_count', (SELECT count(*) FROM public.course_reviews
                     WHERE course_id = ANY(v_cids)),
    'pending_payouts', (SELECT count(*) FROM public.payout_requests
                        WHERE instructor_id = v_uid AND status = 'pending'),
    'certificates_issued', (SELECT count(*) FROM public.certificates
                            WHERE course_id = ANY(v_cids)),
    'avg_progress_pct', (SELECT CASE WHEN count(*) > 0
                        THEN round(avg(
                          CASE WHEN COALESCE(x.total_lessons,0) > 0
                               THEN (x.done_lessons::numeric * 100 / x.total_lessons)
                               ELSE 0 END), 1) ELSE 0 END
                        FROM (
                          SELECT e.student_id, e.course_id,
                            (SELECT count(*) FROM public.lessons l
                             JOIN public.course_sections s2 ON s2.id = l.section_id
                             WHERE s2.course_id = e.course_id) AS total_lessons,
                            (SELECT count(*) FROM public.lesson_progress lp
                             JOIN public.lessons l2 ON l2.id = lp.lesson_id
                             JOIN public.course_sections s3 ON s3.id = l2.section_id
                             WHERE s3.course_id = e.course_id
                               AND lp.student_id = e.student_id AND lp.completed = true) AS done_lessons
                          FROM public.enrollments e
                          WHERE e.course_id = ANY(v_cids)
                            AND e.status IN ('active','completed')
                        ) x),
    'struggling_students', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
               'student_id', x.student_id, 'course_id', x.course_id,
               'progress_pct', CASE WHEN COALESCE(x.total_lessons,0) > 0
                    THEN (x.done_lessons::numeric * 100 / x.total_lessons) ELSE 0 END)
             ORDER BY CASE WHEN COALESCE(x.total_lessons,0) > 0
                    THEN (x.done_lessons::numeric * 100 / x.total_lessons) ELSE 0 END ASC)
      FROM (
        SELECT e.student_id, e.course_id,
          (SELECT count(*) FROM public.lessons l
           JOIN public.course_sections s2 ON s2.id = l.section_id
           WHERE s2.course_id = e.course_id) AS total_lessons,
          (SELECT count(*) FROM public.lesson_progress lp
           JOIN public.lessons l2 ON l2.id = lp.lesson_id
           JOIN public.course_sections s3 ON s3.id = l2.section_id
           WHERE s3.course_id = e.course_id
             AND lp.student_id = e.student_id AND lp.completed = true) AS done_lessons
        FROM public.enrollments e
        WHERE e.course_id = ANY(v_cids) AND e.status = 'active'
      ) x
      WHERE COALESCE(x.total_lessons,0) > 0
        AND (x.done_lessons::numeric * 100 / x.total_lessons) < 30
      LIMIT 10), '[]'::jsonb)
  ) INTO v_res;

  -- Wallet (defensive: table/columns may vary across environments)
  BEGIN
    SELECT jsonb_build_object(
      'available_balance', COALESCE(w.available_balance, 0),
      'pending_balance', COALESCE(w.pending_balance, 0),
      'total_earned', COALESCE(w.total_earned, 0)
    ) INTO v_res
    FROM public.instructor_wallets w WHERE w.instructor_id = v_uid LIMIT 1;
    v_res := COALESCE(v_res, jsonb_build_object('available_balance',0,'pending_balance',0,'total_earned',0));
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_res := jsonb_set(COALESCE(v_res,'{}'::jsonb), '{available_balance}', to_jsonb(0.0), true);
    v_res := jsonb_set(v_res, '{pending_balance}', to_jsonb(0.0), true);
    v_res := jsonb_set(v_res, '{total_earned}', to_jsonb(0.0), true);
  END;

  RETURN v_res;
END;
$function$;

-- ----------------------------------------------------------------------------
-- 3) Admin dashboard (admin/staff only — replaces unguarded platform stats)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_admin_dashboard_stats()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_res jsonb;
BEGIN
  IF auth.uid() IS NULL
     OR NOT (private.is_admin() OR private.staff_has_permission('view_reports')
             OR private.staff_has_permission('manage_payments')) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  SELECT jsonb_build_object(
    'total_users', (SELECT count(*) FROM public.profiles),
    'students', (SELECT count(*) FROM public.profiles WHERE role = 'student'),
    'instructors', (SELECT count(*) FROM public.profiles
                    WHERE role = 'instructor' AND account_status = 'active'),
    'published_courses', (SELECT count(*) FROM public.courses WHERE status = 'published'),
    'pending_courses', (SELECT count(*) FROM public.courses
                        WHERE status IS DISTINCT FROM 'published'
                          AND status IS DISTINCT FROM 'archived'),
    'pending_payments', (SELECT count(*) FROM public.payment_orders WHERE status = 'pending'),
    'pending_applications', (SELECT count(*) FROM public.instructor_applications
                             WHERE status = 'pending'),
    'total_revenue', (SELECT COALESCE(sum(amount), 0) FROM public.payment_orders
                      WHERE status = 'paid'),
    'total_enrollments', (SELECT count(*) FROM public.enrollments),
    'certificates_issued', (SELECT count(*) FROM public.certificates),
    'pending_payouts', (SELECT count(*) FROM public.payout_requests WHERE status = 'pending')
  ) INTO v_res;

  RETURN v_res;
END;
$function$;

-- ----------------------------------------------------------------------------
-- 4) Lesson-content privacy RPCs
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_course_content_bundle(p_course_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_sections jsonb;
  v_lessons jsonb;
  v_full boolean;
BEGIN
  IF p_course_id IS NULL THEN RAISE EXCEPTION 'course_required'; END IF;

  v_full := v_uid IS NOT NULL AND (
    private.is_admin()
    OR private.staff_has_permission('view_courses')
    OR EXISTS (SELECT 1 FROM public.courses c WHERE c.id = p_course_id AND c.instructor_id = v_uid)
    OR EXISTS (SELECT 1 FROM public.enrollments e
               WHERE e.course_id = p_course_id AND e.student_id = v_uid
                 AND e.status IN ('active','completed'))
  );

  SELECT COALESCE(jsonb_agg(to_jsonb(s) ORDER BY s.sort_order), '[]'::jsonb)
    INTO v_sections
  FROM public.course_sections s WHERE s.course_id = p_course_id;

  IF v_full THEN
    SELECT COALESCE(jsonb_agg(to_jsonb(l) ORDER BY l.sort_order), '[]'::jsonb)
      INTO v_lessons
    FROM public.lessons l
    WHERE l.section_id IN (SELECT id FROM public.course_sections WHERE course_id = p_course_id);
  ELSE
    -- visitors / non-enrolled: outline only — NO body, NO file paths/urls
    SELECT COALESCE(jsonb_agg(
             to_jsonb(l) - 'body' - 'storage_path' - 'external_url' - 'attachments'
             ORDER BY l.sort_order), '[]'::jsonb)
      INTO v_lessons
    FROM public.lessons l
    WHERE l.section_id IN (SELECT id FROM public.course_sections WHERE course_id = p_course_id);
  END IF;

  RETURN jsonb_build_object('sections', v_sections, 'lessons', v_lessons, 'full', v_full);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_lesson_content(p_lesson_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_l public.lessons%ROWTYPE;
  v_course_id uuid;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT * INTO v_l FROM public.lessons WHERE id = p_lesson_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'lesson_not_found'; END IF;

  SELECT s.course_id INTO v_course_id FROM public.course_sections s
  WHERE s.id = v_l.section_id;

  IF NOT (
    private.is_admin()
    OR private.staff_has_permission('view_courses')
    OR EXISTS (SELECT 1 FROM public.courses c
               WHERE c.id = v_course_id AND c.instructor_id = v_uid)
    OR EXISTS (SELECT 1 FROM public.enrollments e
               WHERE e.course_id = v_course_id AND e.student_id = v_uid
                 AND e.status IN ('active','completed'))
    OR (EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema='public' AND table_name='lessons'
                  AND column_name='is_preview')
        AND COALESCE((to_jsonb(v_l)->>'is_preview')::boolean, false) = true)
  ) THEN
    RAISE EXCEPTION 'not_enrolled';
  END IF;

  RETURN to_jsonb(v_l);
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_student_dashboard_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_instructor_dashboard_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_stats() TO authenticated;
-- ----------------------------------------------------------------------------
-- 5) Lightweight lesson counts for catalogs (replaces direct lessons reads)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_course_lesson_counts(p_course_ids uuid[])
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = 'public'
AS $$
  SELECT COALESCE(jsonb_object_agg(course_id, cnt), '{}'::jsonb)
  FROM (
    SELECT s.course_id, count(l.id)::int AS cnt
    FROM public.lessons l
    JOIN public.course_sections s ON s.id = l.section_id
    WHERE s.course_id = ANY(COALESCE(p_course_ids, ARRAY[]::uuid[]))
    GROUP BY s.course_id
  ) t
$$;

GRANT EXECUTE ON FUNCTION public.get_course_lesson_counts(uuid[]) TO authenticated, anon;
GRANT EXECUTE ON FUNCTION public.get_course_content_bundle(uuid) TO authenticated, anon;
GRANT EXECUTE ON FUNCTION public.get_lesson_content(uuid) TO authenticated;

SELECT 'lamhah2_m5_dashboards_lessons_applied' AS result;
