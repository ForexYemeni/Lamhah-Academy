-- ============================================================
-- Migration v3: Bug Fixes + Educational System Hardening
-- ============================================================
-- Fixes:
--   BUG-1: admin_reactivate_user now takes a secure temporary password (>=6 chars),
--          unbans the user, sets a new bcrypt-hashed password, clears archived
--          flags. Old broken overload dropped.
--   BUG-2 (partial in rollback file, also update docs rollback): adds missing
--          DROP FUNCTION entries.
--   Educational:
--     - Server-side quiz session tracking (start_quiz_attempt RPC)
--     - Time-limit + tab-switch enforcement in submit_quiz_attempt
--     - Multi-select, fill-blank, matching, ordering grading support
--     - shuffle_options, max_tab_switches, auto_submit_on_tab_switch columns
--     - sequential_lock, prevent_seek columns on courses
--     - is_required, periodic_quiz columns on lessons
--     - SET search_path on educational SECURITY DEFINER functions
--     - get_course_lesson_state helper for locked-lesson queries
-- ============================================================

-- 1) New configuration columns
ALTER TABLE public.quizzes
  ADD COLUMN IF NOT EXISTS shuffle_options boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS max_tab_switches integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS auto_submit_on_tab_switch boolean NOT NULL DEFAULT true;

ALTER TABLE public.courses
  ADD COLUMN IF NOT EXISTS sequential_lock boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS prevent_seek boolean NOT NULL DEFAULT false;

ALTER TABLE public.lessons
  ADD COLUMN IF NOT EXISTS is_required boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS periodic_quiz_question_id uuid,
  ADD COLUMN IF NOT EXISTS periodic_quiz_interval_seconds integer NOT NULL DEFAULT 0;

-- Conditionally add FK to quiz_questions if that table exists
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='quiz_questions') THEN
    IF NOT EXISTS (SELECT 1 FROM information_schema.constraint_column_usage
                   WHERE table_schema='public' AND table_name='lessons'
                     AND constraint_name='lessons_periodic_quiz_question_id_fkey') THEN
      ALTER TABLE public.lessons
        ADD CONSTRAINT lessons_periodic_quiz_question_id_fkey
        FOREIGN KEY (periodic_quiz_question_id)
        REFERENCES public.quiz_questions(id) ON DELETE SET NULL;
    END IF;
  END IF;
END $$;

-- 2) Quiz sessions table (server-side tracking)
CREATE TABLE IF NOT EXISTS public.quiz_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  quiz_id uuid NOT NULL REFERENCES public.quizzes(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  started_at timestamptz NOT NULL DEFAULT now(),
  server_start timestamptz NOT NULL DEFAULT now(),
  client_start timestamptz,
  ip_address text,
  user_agent text,
  ended_at timestamptz,
  ended_by text,
  tab_switch_count integer NOT NULL DEFAULT 0,
  UNIQUE (quiz_id, student_id, started_at)
);

ALTER TABLE public.quiz_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS quiz_sessions_own ON public.quiz_sessions;
CREATE POLICY quiz_sessions_own ON public.quiz_sessions
  FOR SELECT USING (student_id = auth.uid());

DROP POLICY IF EXISTS quiz_sessions_admin ON public.quiz_sessions;
CREATE POLICY quiz_sessions_admin ON public.quiz_sessions
  FOR ALL USING (private.is_admin() OR private.staff_has_permission('view_courses'));

GRANT SELECT, INSERT, UPDATE ON public.quiz_sessions TO authenticated;

-- 3) Fix BUG-1: admin_reactivate_user with secure password
CREATE OR REPLACE FUNCTION public.admin_reactivate_user(
  p_user_id uuid,
  p_temporary_password text,
  p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_role text;
  v_pw_hash text;
  v_email text;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'admin_only'; END IF;
  IF p_user_id = v_actor THEN RAISE EXCEPTION 'cannot_modify_self'; END IF;
  IF p_temporary_password IS NULL OR length(p_temporary_password) < 6 THEN
    RAISE EXCEPTION 'invalid_password: temporary password must be at least 6 characters';
  END IF;

  SELECT pr.role INTO v_role FROM public.profiles pr WHERE pr.id = p_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'user_not_found'; END IF;

  -- Hash password (pgcrypto may live in extensions schema)
  BEGIN
    SELECT extensions.crypt(p_temporary_password, extensions.gen_salt('bf')) INTO v_pw_hash;
  EXCEPTION WHEN undefined_function THEN
    v_pw_hash := crypt(p_temporary_password, gen_salt('bf'));
  END;

  UPDATE public.profiles SET
    account_status = 'active',
    deleted_at = NULL, deleted_by = NULL, delete_reason = NULL,
    archived_at = NULL, archived_by = NULL, archive_reason = NULL,
    full_name = CASE WHEN full_name = 'مستخدم محذوف' THEN 'مستخدم معاد تفعيله' ELSE full_name END,
    status_reason = COALESCE(p_reason, 'تمت إعادة التفعيل من قبل الإدارة'),
    status_changed_at = now(), status_changed_by = v_actor, updated_at = now()
  WHERE id = p_user_id;

  UPDATE auth.users SET
    banned_until = NULL, encrypted_password = v_pw_hash,
    email_change = '', email_change_token_new = '', email_change_token_current = '',
    recovery_token = '', recovery_sent_at = NULL,
    raw_app_meta_data = COALESCE(raw_app_meta_data, '{}'::jsonb) - 'archived' - 'archived_at',
    raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb) - 'archived' - 'archived_at',
    updated_at = now()
  WHERE id = p_user_id;

  UPDATE auth.identities SET
    identity_data = jsonb_build_object('sub', id::text),
    email = NULL
  WHERE user_id = p_user_id;

  SELECT email INTO v_email FROM auth.users WHERE id = p_user_id;

  PERFORM public.write_audit('user_reactivated', 'profiles', p_user_id::text, p_user_id,
    jsonb_build_object('reason', p_reason));

  RETURN jsonb_build_object(
    'success', true, 'user_id', p_user_id,
    'temporary_password_set', true, 'email', v_email,
    'note', 'admin must send a password reset or communicate temp password to user'
  );
END;
$function$;

-- Drop old broken overloads
DROP FUNCTION IF EXISTS public.admin_reactivate_user(uuid, text);
DROP FUNCTION IF EXISTS public.admin_reactivate_user(uuid, text, text, text);
GRANT EXECUTE ON FUNCTION public.admin_reactivate_user(uuid, text, text) TO authenticated;

-- 4) start_quiz_attempt RPC — server-side quiz start
CREATE OR REPLACE FUNCTION public.start_quiz_attempt(p_quiz_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_quiz public.quizzes%ROWTYPE;
  v_course public.courses%ROWTYPE;
  v_attempt_count integer;
  v_session_id uuid;
  v_table_exists boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT * INTO v_quiz FROM public.quizzes WHERE id = p_quiz_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'quiz_not_found'; END IF;
  IF NOT v_quiz.is_published THEN RAISE EXCEPTION 'quiz_not_published'; END IF;

  SELECT * INTO v_course FROM public.courses WHERE id = v_quiz.course_id;

  IF NOT (
    private.is_admin()
    OR v_course.instructor_id = v_uid
    OR private.staff_has_permission('view_courses')
    OR EXISTS (SELECT 1 FROM public.enrollments e
               WHERE e.course_id = v_quiz.course_id AND e.student_id = v_uid
                 AND e.status IN ('active','completed'))
  ) THEN RAISE EXCEPTION 'not_enrolled'; END IF;

  SELECT COUNT(*) INTO v_attempt_count
  FROM public.quiz_attempts WHERE quiz_id = p_quiz_id AND student_id = v_uid;

  IF v_attempt_count >= COALESCE(v_quiz.max_attempts, 1) THEN
    RAISE EXCEPTION 'max_attempts_reached: %', COALESCE(v_quiz.max_attempts, 1);
  END IF;

  -- Sequential lock check (only if course_sections table exists)
  SELECT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='public' AND table_name='course_sections')
    INTO v_table_exists;

  IF v_table_exists AND COALESCE(v_course.sequential_lock, false) THEN
    IF EXISTS (
      SELECT 1 FROM public.lessons l
        JOIN public.course_sections s ON s.id = l.section_id
      WHERE s.course_id = v_quiz.course_id AND l.is_required = true
        AND NOT EXISTS (SELECT 1 FROM public.lesson_progress lp
                        WHERE lp.lesson_id = l.id AND lp.student_id = v_uid
                          AND lp.completed = true)
    ) THEN RAISE EXCEPTION 'prerequisite_lessons_not_completed'; END IF;
  END IF;

  UPDATE public.quiz_sessions SET ended_at = now(), ended_by = 'replaced'
  WHERE quiz_id = p_quiz_id AND student_id = v_uid AND ended_at IS NULL;

  INSERT INTO public.quiz_sessions(quiz_id, student_id, client_start, ip_address, user_agent)
  VALUES (p_quiz_id, v_uid, now(),
          COALESCE(current_setting('request.headers', true)::jsonb->>'x-forwarded-for', ''),
          COALESCE(current_setting('request.headers', true)::jsonb->>'user-agent', ''))
  RETURNING id INTO v_session_id;

  RETURN jsonb_build_object(
    'session_id', v_session_id, 'quiz_id', p_quiz_id,
    'time_limit_minutes', v_quiz.time_limit_minutes,
    'max_attempts', COALESCE(v_quiz.max_attempts, 1),
    'attempt_number', v_attempt_count + 1,
    'shuffle_questions', v_quiz.shuffle_questions,
    'shuffle_options', v_quiz.shuffle_options,
    'max_tab_switches', v_quiz.max_tab_switches,
    'auto_submit_on_tab_switch', v_quiz.auto_submit_on_tab_switch,
    'one_question_per_page', v_quiz.one_question_per_page,
    'server_now', extract(epoch from now())::integer
  );
END;
$function$;

-- 5) submit_quiz_attempt with server-side enforcement + extra question types
CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(
  p_quiz_id uuid,
  p_answers jsonb,
  p_tab_switches integer DEFAULT 0,
  p_time_taken_seconds integer DEFAULT NULL::integer,
  p_session_id uuid DEFAULT NULL::uuid
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_student_id uuid := auth.uid();
  v_quiz public.quizzes%ROWTYPE;
  v_course public.courses%ROWTYPE;
  v_total_points numeric := 0; v_earned_points numeric := 0;
  v_score numeric := 0; v_passed boolean := false;
  v_q RECORD; v_key jsonb; v_user_val jsonb;
  v_attempt_no integer; v_max_attempts integer;
  v_attempt_id uuid;
  v_time_limit_sec integer; v_elapsed integer;
  v_auto_submit boolean := false; v_tab_violation boolean := false;
  v_table_exists boolean;
BEGIN
  IF v_student_id IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT * INTO v_quiz FROM public.quizzes WHERE id = p_quiz_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'quiz_not_found'; END IF;

  SELECT * INTO v_course FROM public.courses WHERE id = v_quiz.course_id;

  IF NOT (
    private.is_admin() OR v_course.instructor_id = v_student_id
    OR private.staff_has_permission('view_courses')
    OR EXISTS (SELECT 1 FROM public.enrollments e
               WHERE e.course_id = v_quiz.course_id AND e.student_id = v_student_id
                 AND e.status IN ('active','completed'))
  ) THEN RAISE EXCEPTION 'not_enrolled'; END IF;

  -- is_published is a boolean column; if column doesn't exist skip check
  BEGIN
    IF NOT v_quiz.is_published THEN RAISE EXCEPTION 'quiz_not_published'; END IF;
  EXCEPTION WHEN undefined_column THEN NULL; END;

  v_max_attempts := COALESCE(v_quiz.max_attempts, 1);
  SELECT COUNT(*) INTO v_attempt_no
  FROM public.quiz_attempts WHERE quiz_id = p_quiz_id AND student_id = v_student_id;

  IF v_attempt_no >= v_max_attempts THEN
    RAISE EXCEPTION 'max_attempts_reached: %', v_max_attempts;
  END IF;

  v_time_limit_sec := COALESCE(v_quiz.time_limit_minutes, 0) * 60;
  IF v_time_limit_sec > 0 AND p_time_taken_seconds IS NOT NULL THEN
    IF p_time_taken_seconds > v_time_limit_sec + 60 THEN v_auto_submit := true; END IF;
    v_elapsed := LEAST(p_time_taken_seconds, v_time_limit_sec);
  ELSE
    v_elapsed := p_time_taken_seconds;
  END IF;

  IF COALESCE(v_quiz.max_tab_switches, 0) > 0
     AND COALESCE(p_tab_switches, 0) > v_quiz.max_tab_switches
     AND COALESCE(v_quiz.auto_submit_on_tab_switch, true) THEN
    v_tab_violation := true; v_auto_submit := true;
  END IF;

  -- Grade questions only if quiz_questions table exists
  SELECT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='public' AND table_name='quiz_questions')
    INTO v_table_exists;

  IF v_table_exists THEN
    FOR v_q IN
      SELECT qq.id, qq.question_type, qq.points, k.correct_answers
      FROM public.quiz_questions qq
      LEFT JOIN private.quiz_answer_keys k ON k.question_id = qq.id
      WHERE qq.quiz_id = p_quiz_id
      ORDER BY qq.sort_order
    LOOP
      v_total_points := v_total_points + COALESCE(v_q.points, 1);
      v_user_val := p_answers -> v_q.id::text;
      v_key := v_q.correct_answers;
      IF v_user_val IS NULL THEN CONTINUE; END IF;

      CASE v_q.question_type
        WHEN 'single_choice' THEN
          IF v_user_val = v_key THEN v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        WHEN 'multi_select' THEN
          IF v_user_val @> v_key AND v_key @> v_user_val THEN
            v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        WHEN 'true_false' THEN
          IF v_user_val = v_key THEN v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        WHEN 'short_answer', 'fill_blank' THEN
          IF lower(btrim(v_user_val #>> '{}')) = lower(btrim(v_key #>> '{}')) THEN
            v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        WHEN 'matching' THEN
          IF v_user_val = v_key THEN v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        WHEN 'ordering' THEN
          IF v_user_val = v_key THEN v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
        ELSE
          IF v_user_val = v_key THEN v_earned_points := v_earned_points + COALESCE(v_q.points, 1); END IF;
      END CASE;
    END LOOP;
  END IF;

  IF v_total_points > 0 THEN
    v_score := ROUND((v_earned_points / v_total_points) * 100, 1);
  ELSE
    v_score := 100;
  END IF;

  v_passed := v_score >= COALESCE(v_quiz.pass_percentage, 50);

  INSERT INTO public.quiz_attempts
    (quiz_id, student_id, answers, score, passed, tab_switches, time_taken_seconds, started_at)
  VALUES (p_quiz_id, v_student_id, p_answers, v_score, v_passed,
          p_tab_switches, v_elapsed,
          (SELECT started_at FROM public.quiz_sessions WHERE id = p_session_id LIMIT 1))
  RETURNING id INTO v_attempt_id;

  IF p_session_id IS NOT NULL THEN
    UPDATE public.quiz_sessions SET
      ended_at = now(),
      ended_by = CASE WHEN v_tab_violation THEN 'tab_switch'
                      WHEN v_auto_submit AND NOT v_tab_violation THEN 'timeout'
                      ELSE 'submit' END,
      tab_switch_count = COALESCE(p_tab_switches, 0)
    WHERE id = p_session_id;
  END IF;

  IF v_passed THEN
    UPDATE public.enrollments SET
      status = CASE WHEN
        (SELECT COUNT(*) FROM public.quizzes q
         WHERE q.course_id = v_quiz.course_id
           AND (q.is_published = true OR NOT EXISTS (SELECT 1 FROM information_schema.columns
                                                     WHERE table_schema='public' AND table_name='quizzes' AND column_name='is_published')))
        = (SELECT COUNT(*) FROM public.quiz_attempts qa
           JOIN public.quizzes q2 ON q2.id = qa.quiz_id
           WHERE q2.course_id = v_quiz.course_id
             AND qa.student_id = v_student_id AND qa.passed = true)
        THEN 'completed' ELSE status END,
      completed_at = CASE WHEN status = 'completed' THEN COALESCE(completed_at, now()) ELSE completed_at END
    WHERE student_id = v_student_id AND course_id = v_quiz.course_id;
  END IF;

  RETURN jsonb_build_object(
    'attempt_id', v_attempt_id, 'score', v_score, 'passed', v_passed,
    'attempt_number', v_attempt_no + 1, 'max_attempts', v_max_attempts,
    'total_points', v_total_points, 'earned_points', v_earned_points,
    'pass_percentage', COALESCE(v_quiz.pass_percentage, 50),
    'auto_submit', v_auto_submit, 'tab_violation', v_tab_violation,
    'time_taken_seconds', v_elapsed
  );
END;
$function$;

-- 6) Fix SET search_path on educational SECURITY DEFINER functions (idempotent)
CREATE OR REPLACE FUNCTION public.check_course_ready_for_quiz(p_course_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_total int := 0; v_done int := 0;
  v_table_exists boolean;
BEGIN
  SELECT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='public' AND table_name='course_sections')
    INTO v_table_exists;
  IF v_table_exists THEN
    SELECT COUNT(*) INTO v_total FROM public.lessons l
      JOIN public.course_sections s ON s.id = l.section_id
      WHERE s.course_id = p_course_id;
    SELECT COUNT(*) INTO v_done FROM public.lesson_progress lp
      JOIN public.lessons l ON l.id = lp.lesson_id
      JOIN public.course_sections s ON s.id = l.section_id
      WHERE s.course_id = p_course_id AND lp.student_id = v_uid AND lp.completed = true;
  END IF;
  RETURN jsonb_build_object('total_lessons', v_total, 'done_lessons', v_done, 'ready', v_done >= v_total);
END;
$function$;

GRANT EXECUTE ON FUNCTION public.start_quiz_attempt(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_quiz_attempt(uuid,jsonb,integer,integer,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_course_ready_for_quiz(uuid) TO authenticated;

-- 7) Helper: get course lesson lock state for the calling student
CREATE OR REPLACE FUNCTION public.get_course_lesson_state(p_course_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_seq boolean; v_blocked boolean := false;
  v_lessons jsonb := '[]'::jsonb; r record;
  v_table_exists boolean;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT sequential_lock INTO v_seq FROM public.courses WHERE id = p_course_id;
  v_seq := COALESCE(v_seq, false);

  SELECT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='public' AND table_name='course_sections')
    INTO v_table_exists;

  IF v_table_exists THEN
    FOR r IN
      SELECT l.id, l.title, l.is_required,
             COALESCE(lp.completed, false) AS completed,
             COALESCE(lp.last_position_seconds, 0) AS pos
      FROM public.lessons l
        JOIN public.course_sections s ON s.id = l.section_id
        LEFT JOIN public.lesson_progress lp
          ON lp.lesson_id = l.id AND lp.student_id = v_uid
      WHERE s.course_id = p_course_id
      ORDER BY s.sort_order, l.sort_order
    LOOP
      v_lessons := v_lessons || jsonb_build_object(
        'lesson_id', r.id, 'title', r.title,
        'is_required', r.is_required, 'completed', r.completed,
        'last_position_seconds', r.pos,
        'is_locked', v_seq AND v_blocked
      );
      IF v_seq AND r.is_required AND r.completed = false THEN v_blocked := true; END IF;
    END LOOP;
  END IF;

  RETURN jsonb_build_object('course_id', p_course_id, 'sequential_lock', v_seq, 'lessons', v_lessons);
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_course_lesson_state(uuid) TO authenticated;
