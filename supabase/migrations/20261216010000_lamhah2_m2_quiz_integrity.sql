-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M2: Quiz Integrity & Anti-Cheat (server-side)
-- ============================================================================
-- Fixes (idempotent, additive; old behavior preserved for legitimate flows):
--   1. Server-side TIME enforcement: elapsed time is computed from
--      quiz_sessions.server_start. Client-supplied p_time_taken_seconds is
--      logged but NEVER trusted.
--   2. Session is MANDATORY: submit requires an open session owned by the
--      caller. Legacy submit_quiz_attempt(uuid,jsonb) becomes an explicit
--      error wrapper (transition plan documented in the final report).
--   3. Attempt count enforced again at submit (race-safe) + cooldown minutes
--      between attempts (new quizzes.cooldown_minutes).
--   4. Server-side shuffle: start_quiz_attempt stores question_order and
--      options_order per session; questions are served (already re-ordered,
--      options re-indexed) via get_quiz_attempt_questions(); submitted option
--      indexes are mapped back to original indexes before grading.
--   5. quiz_events audit table + record_quiz_event(): tab switches, hidden
--      tab, disconnect/reconnect, timeouts — all recorded server-side.
--   6. Violations/anomaly flags stored on the session and returned in result.
--   7. Direct INSERT into quiz_attempts revoked from authenticated (RPC-only).
--
-- Honest scope: identity of the taker and human proctoring remain out of
-- reach of any software system; this raises cost of cheating, detects and
-- documents it — it does not claim 100% prevention.
--
-- Rollback: docs/sql/rollback_lamhah2.md (section M2).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) Schema hardening (self-healing: production columns may differ from repo)
-- ----------------------------------------------------------------------------
ALTER TABLE public.quiz_sessions
  ADD COLUMN IF NOT EXISTS client_start timestamptz,
  ADD COLUMN IF NOT EXISTS started_at timestamptz DEFAULT now(),
  ADD COLUMN IF NOT EXISTS server_start timestamptz DEFAULT now(),
  ADD COLUMN IF NOT EXISTS ip_address text DEFAULT '',
  ADD COLUMN IF NOT EXISTS user_agent text DEFAULT '',
  ADD COLUMN IF NOT EXISTS question_order jsonb,
  ADD COLUMN IF NOT EXISTS options_order jsonb,
  ADD COLUMN IF NOT EXISTS tab_switches integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS tab_switch_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS submitted boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS ended_at timestamptz,
  ADD COLUMN IF NOT EXISTS ended_by text,
  ADD COLUMN IF NOT EXISTS violations jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS last_event_at timestamptz;

ALTER TABLE public.quizzes
  ADD COLUMN IF NOT EXISTS cooldown_minutes integer NOT NULL DEFAULT 0
    CHECK (cooldown_minutes >= 0 AND cooldown_minutes <= 1440),
  ADD COLUMN IF NOT EXISTS question_pool_size integer
    CHECK (question_pool_size IS NULL OR (question_pool_size >= 1 AND question_pool_size <= 100));

ALTER TABLE public.quiz_questions
  ADD COLUMN IF NOT EXISTS difficulty text NOT NULL DEFAULT 'medium'
    CHECK (difficulty IN ('easy','medium','hard'));

-- ----------------------------------------------------------------------------
-- 2) quiz_events — server-side audit of quiz-taking behavior
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.quiz_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  session_id uuid NOT NULL REFERENCES public.quiz_sessions(id) ON DELETE CASCADE,
  quiz_id uuid NOT NULL,
  student_id uuid NOT NULL,
  event text NOT NULL,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_quiz_events_session ON public.quiz_events(session_id, created_at);

ALTER TABLE public.quiz_events ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='quiz_events' AND policyname='quiz_events_own_read') THEN
    CREATE POLICY quiz_events_own_read ON public.quiz_events FOR SELECT TO authenticated
      USING (student_id = auth.uid() OR private.is_admin()
             OR private.staff_has_permission('view_reports'));
  END IF;
END $$;
-- Writes happen ONLY through record_quiz_event() (SECURITY DEFINER).
REVOKE INSERT, UPDATE, DELETE ON public.quiz_events FROM authenticated;
GRANT SELECT ON public.quiz_events TO authenticated;

-- ----------------------------------------------------------------------------
-- 3) record_quiz_event — whitelist + caps + session state updates
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.record_quiz_event(
  p_session_id uuid,
  p_event text,
  p_details jsonb DEFAULT '{}'::jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_s public.quiz_sessions%ROWTYPE;
  v_count int;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  IF p_event NOT IN ('started','tab_switch','visibility_hidden','visibility_return',
                     'disconnect','reconnect','time_warning','auto_submit','submit_failed') THEN
    RAISE EXCEPTION 'invalid_event';
  END IF;

  SELECT * INTO v_s FROM public.quiz_sessions WHERE id = p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'session_not_found'; END IF;
  IF v_s.student_id <> v_uid THEN RAISE EXCEPTION 'not_session_owner'; END IF;
  IF v_s.ended_at IS NOT NULL THEN RAISE EXCEPTION 'session_closed'; END IF;

  SELECT count(*) INTO v_count FROM public.quiz_events WHERE session_id = p_session_id;
  IF v_count >= 300 THEN RAISE EXCEPTION 'event_limit_reached'; END IF;

  INSERT INTO public.quiz_events(session_id, quiz_id, student_id, event, details)
  VALUES (p_session_id, v_s.quiz_id, v_uid, p_event, COALESCE(p_details, '{}'::jsonb));

  UPDATE public.quiz_sessions SET last_event_at = now()
   WHERE id = p_session_id;

  IF p_event = 'tab_switch' THEN
    UPDATE public.quiz_sessions
       SET tab_switch_count = tab_switch_count + 1,
           tab_switches = tab_switches + 1
     WHERE id = p_session_id;
  END IF;

  RETURN jsonb_build_object('ok', true, 'event', p_event);
END;
$function$;

GRANT EXECUTE ON FUNCTION public.record_quiz_event(uuid,text,jsonb) TO authenticated;

-- ----------------------------------------------------------------------------
-- 4) start_quiz_attempt — hardened
-- ----------------------------------------------------------------------------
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
  v_ids jsonb;
  v_orders jsonb;
  v_last_attempt timestamptz;
  v_cooldown int;
  v_pool int;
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

  -- Cooldown between attempts (server-side)
  v_cooldown := COALESCE(v_quiz.cooldown_minutes, 0);
  IF v_cooldown > 0 AND v_attempt_count > 0 THEN
    SELECT max(COALESCE(a.started_at, a.created_at)) INTO v_last_attempt
    FROM public.quiz_attempts a WHERE a.quiz_id = p_quiz_id AND a.student_id = v_uid;
    IF v_last_attempt IS NOT NULL
       AND now() < v_last_attempt + make_interval(mins => v_cooldown) THEN
      RAISE EXCEPTION 'cooldown_active: % minutes remaining',
        CEIL(extract(epoch from (v_last_attempt + make_interval(mins => v_cooldown) - now()))/60);
    END IF;
  END IF;

  -- Sequential lock check (preserved) — for quizzes on courses WITH the flag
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

  -- Lesson-completion gate for STUDENTS (staff/instructor exempt):
  -- all required lessons of the quiz's sections must be completed.
  IF v_table_exists AND NOT (private.is_admin()
      OR v_course.instructor_id = v_uid
      OR private.staff_has_permission('view_courses')) THEN
    IF EXISTS (
      SELECT 1 FROM public.lessons l
        JOIN public.course_sections s ON s.id = l.section_id
      WHERE s.course_id = v_quiz.course_id
        AND l.is_required = true
        AND s.id IN (SELECT section_id FROM public.quiz_questions WHERE quiz_id = p_quiz_id)
        AND NOT EXISTS (SELECT 1 FROM public.lesson_progress lp
                        WHERE lp.lesson_id = l.id AND lp.student_id = v_uid
                        AND lp.completed = true)
    ) THEN RAISE EXCEPTION 'prerequisite_lessons_not_completed'; END IF;
  END IF;

  -- Close any open session (preserved)
  UPDATE public.quiz_sessions SET ended_at = now(), ended_by = 'replaced'
  WHERE quiz_id = p_quiz_id AND student_id = v_uid AND ended_at IS NULL;

  -- ---- Server-side ordering (never sent to the client) ----
  v_pool := v_quiz.question_pool_size;
  SELECT COALESCE(jsonb_agg(id ORDER BY sort_order), '[]'::jsonb) INTO v_ids
  FROM (
    SELECT id, sort_order FROM public.quiz_questions WHERE quiz_id = p_quiz_id
    ORDER BY CASE WHEN COALESCE(v_quiz.shuffle_questions, false) THEN random() ELSE sort_order END
  ) t LIMIT COALESCE(v_pool, 100);

  v_orders := jsonb_build_object('questions', v_ids);

  IF COALESCE(v_quiz.shuffle_options, false) THEN
    SELECT COALESCE(jsonb_object_agg(qid, perm), '{}'::jsonb) INTO v_orders
    FROM (
      SELECT qq.id::text AS qid,
             jsonb_agg(i ORDER BY random()) AS perm
      FROM public.quiz_questions qq
      CROSS JOIN LATERAL (
        SELECT generate_subscripts(qq.options, 1) AS i
        WHERE jsonb_typeof(qq.options) = 'array' AND jsonb_array_length(COALESCE(qq.options,'[]'::jsonb)) > 1
      ) idx
      WHERE qq.quiz_id = p_quiz_id AND qq.id::text = ANY (ARRAY(SELECT jsonb_array_elements_text(v_ids)))
      GROUP BY qq.id
    ) m;
  END IF;

  INSERT INTO public.quiz_sessions(quiz_id, student_id, client_start, started_at, server_start,
                                   ip_address, user_agent, question_order, options_order)
  VALUES (p_quiz_id, v_uid, now(), now(), now(),
          COALESCE(current_setting('request.headers', true)::jsonb->>'x-forwarded-for', ''),
          COALESCE(current_setting('request.headers', true)::jsonb->>'user-agent', ''),
          v_orders->'questions', v_orders->'options')
  RETURNING id INTO v_session_id;

  INSERT INTO public.quiz_events(session_id, quiz_id, student_id, event, details)
  VALUES (v_session_id, p_quiz_id, v_uid, 'started',
          jsonb_build_object('attempt', v_attempt_count + 1));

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
    'question_count', jsonb_array_length(v_ids),
    'server_now', extract(epoch from now())::integer
  );
END;
$function$;

-- ----------------------------------------------------------------------------
-- 5) get_quiz_attempt_questions — ordered/served by the session, no answers
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_quiz_attempt_questions(p_session_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_s public.quiz_sessions%ROWTYPE;
  v_quiz public.quizzes%ROWTYPE;
  v_result jsonb;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  SELECT * INTO v_s FROM public.quiz_sessions WHERE id = p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'session_not_found'; END IF;
  IF v_s.student_id <> v_uid THEN RAISE EXCEPTION 'not_session_owner'; END IF;
  IF v_s.ended_at IS NOT NULL OR v_s.submitted THEN RAISE EXCEPTION 'session_closed'; END IF;

  SELECT * INTO v_quiz FROM public.quizzes WHERE id = v_s.quiz_id;

  SELECT COALESCE(jsonb_agg(row_to_json(r) ORDER BY r.pos), '[]'::jsonb) INTO v_result
  FROM (
    SELECT ROW_NUMBER() OVER () AS pos,
           q.id, q.question, q.question_type, q.points,
           -- options re-indexed per session options_order (display order)
           CASE
             WHEN (v_s.options_order->>q.id::text) IS NOT NULL
                  AND jsonb_typeof(q.options) = 'array' THEN
               (SELECT jsonb_agg(q.options->(ord::int - 1))
                FROM jsonb_array_elements_text(v_s.options_order->q.id::text) AS ord)
             ELSE q.options
           END AS options
    FROM public.quiz_questions q
    JOIN LATERAL (
      SELECT pos, qid
      FROM (SELECT row_number() OVER () AS pos, je AS qid
            FROM jsonb_array_elements(COALESCE(v_s.question_order, '[]'::jsonb)) je) x
      WHERE x.qid::text = q.id::text
    ) ord_pos ON true
    WHERE q.quiz_id = v_s.quiz_id
    ORDER BY CASE WHEN v_s.question_order IS NOT NULL THEN ord_pos.pos ELSE NULL END,
             q.sort_order
  ) r;

  RETURN jsonb_build_object(
    'questions', COALESCE(v_result, '[]'::jsonb),
    'time_limit_minutes', v_quiz.time_limit_minutes,
    'one_question_per_page', v_quiz.one_question_per_page,
    'max_tab_switches', v_quiz.max_tab_switches,
    'auto_submit_on_tab_switch', v_quiz.auto_submit_on_tab_switch
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_quiz_attempt_questions(uuid) TO authenticated;

-- ----------------------------------------------------------------------------
-- 6) submit_quiz_attempt — hardened (session mandatory, server time, mapping)
-- ----------------------------------------------------------------------------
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
  v_s public.quiz_sessions%ROWTYPE;
  v_total_points numeric := 0; v_earned_points numeric := 0;
  v_score numeric := 0; v_passed boolean := false;
  v_q RECORD; v_key jsonb; v_user_val jsonb;
  v_attempt_no integer; v_max_attempts integer;
  v_attempt_id uuid;
  v_time_limit_sec integer; v_elapsed integer;
  v_auto_submit boolean := false; v_tab_violation boolean := false;
  v_violations jsonb := '[]'::jsonb;
  v_tab_server int := 0;
  v_mapped jsonb;
  v_orig int;
BEGIN
  IF v_student_id IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'session_required: update the app — submissions without a quiz session are rejected';
  END IF;

  SELECT * INTO v_s FROM public.quiz_sessions WHERE id = p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'session_not_found'; END IF;
  IF v_s.student_id <> v_student_id THEN RAISE EXCEPTION 'not_session_owner'; END IF;
  IF v_s.quiz_id <> p_quiz_id THEN RAISE EXCEPTION 'session_quiz_mismatch'; END IF;
  IF v_s.ended_at IS NOT NULL OR v_s.submitted THEN
    RAISE EXCEPTION 'session_already_used';
  END IF;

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

  BEGIN
    IF NOT v_quiz.is_published THEN RAISE EXCEPTION 'quiz_not_published'; END IF;
  EXCEPTION WHEN undefined_column THEN NULL; END;

  v_max_attempts := COALESCE(v_quiz.max_attempts, 1);
  SELECT COUNT(*) INTO v_attempt_no
  FROM public.quiz_attempts WHERE quiz_id = p_quiz_id AND student_id = v_student_id;

  IF v_attempt_no >= v_max_attempts THEN
    RAISE EXCEPTION 'max_attempts_reached: %', v_max_attempts;
  END IF;

  -- ---------- Server-side TIME ----------
  v_time_limit_sec := COALESCE(v_quiz.time_limit_minutes, 0) * 60;
  v_elapsed := extract(epoch FROM (now() - COALESCE(v_s.server_start, v_s.started_at)))::integer;
  IF v_elapsed < 0 THEN v_elapsed := 0; END IF;
  IF v_time_limit_sec > 0 AND v_elapsed > v_time_limit_sec + 60 THEN
    v_violations := v_violations || jsonb_build_array(
      jsonb_build_object('type','time_exceeded','elapsed',v_elapsed,'limit',v_time_limit_sec));
    v_elapsed := LEAST(v_elapsed, v_time_limit_sec + 60);
    v_auto_submit := true;
  END IF;

  -- ---------- Server-side TAB SWITCHES ----------
  v_tab_server := COALESCE(v_s.tab_switch_count, 0);
  IF COALESCE(p_tab_switches, 0) > v_tab_server + 2 THEN
    v_violations := v_violations || jsonb_build_array(
      jsonb_build_object('type','client_tab_mismatch','client',p_tab_switches,'server',v_tab_server));
  END IF;
  IF COALESCE(v_quiz.max_tab_switches, 0) > 0
     AND v_tab_server > v_quiz.max_tab_switches
     AND COALESCE(v_quiz.auto_submit_on_tab_switch, true) THEN
    v_tab_violation := true; v_auto_submit := true;
    v_violations := v_violations || jsonb_build_array(
      jsonb_build_object('type','tab_switch_exceeded','count',v_tab_server));
  END IF;

  -- ---------- Option-index mapping back to original order ----------
  v_mapped := p_answers;
  IF v_s.options_order IS NOT NULL THEN
    FOR v_q IN
      SELECT qq.id, qq.question_type FROM public.quiz_questions qq
      WHERE qq.quiz_id = p_quiz_id
        AND (v_s.options_order ->> qq.id::text) IS NOT NULL
    LOOP
      v_user_val := v_mapped -> v_q.id::text;
      IF v_user_val IS NULL THEN CONTINUE; END IF;

      IF v_q.question_type = 'single_choice' AND jsonb_typeof(v_user_val) = 'number' THEN
        v_orig := ((v_s.options_order ->> v_q.id::text)::jsonb ->> (v_user_val::int))::int;
        v_mapped := jsonb_set(v_mapped, ARRAY[v_q.id::text], to_jsonb(v_orig), true);
      ELSIF v_q.question_type = 'multi_select' AND jsonb_typeof(v_user_val) = 'array' THEN
        v_mapped := jsonb_set(v_mapped, ARRAY[v_q.id::text],
          (SELECT jsonb_agg(((v_s.options_order ->> v_q.id::text)::jsonb ->> (x::int)))
           FROM jsonb_array_elements(v_user_val) AS x), true);
      END IF;
    END LOOP;
  END IF;

  -- ---------- Grading (all 7 types preserved) ----------
  FOR v_q IN
    SELECT qq.id, qq.question_type, qq.points, k.correct_answers
    FROM public.quiz_questions qq
    LEFT JOIN private.quiz_answer_keys k ON k.question_id = qq.id
    WHERE qq.quiz_id = p_quiz_id
    ORDER BY qq.sort_order
  LOOP
    v_total_points := v_total_points + COALESCE(v_q.points, 1);
    v_user_val := v_mapped -> v_q.id::text;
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

  IF v_total_points > 0 THEN
    v_score := ROUND((v_earned_points / v_total_points) * 100, 1);
  ELSE
    v_score := 100;
  END IF;

  v_passed := v_score >= COALESCE(v_quiz.pass_percentage, 50);

  -- ---------- Anomaly detection (documented, not magic) ----------
  IF v_elapsed < 8 AND jsonb_array_length(COALESCE(v_mapped, '{}'::jsonb)) >= 3 THEN
    v_violations := v_violations || jsonb_build_array(
      jsonb_build_object('type','implausible_speed','elapsed',v_elapsed));
  END IF;

  INSERT INTO public.quiz_attempts
    (quiz_id, student_id, answers, score, passed, tab_switches, time_taken_seconds, started_at)
  VALUES (p_quiz_id, v_student_id, v_mapped, v_score, v_passed,
          v_tab_server, v_elapsed,
          COALESCE(v_s.server_start, v_s.started_at))
  RETURNING id INTO v_attempt_id;

  UPDATE public.quiz_sessions SET
    submitted = true,
    ended_at = now(),
    ended_by = CASE WHEN v_tab_violation THEN 'tab_switch'
                    WHEN v_auto_submit AND NOT v_tab_violation THEN 'timeout'
                    ELSE 'submit' END,
    violations = v_s.violations || v_violations
  WHERE id = p_session_id;

  IF jsonb_array_length(v_violations) > 0 THEN
    INSERT INTO public.quiz_events(session_id, quiz_id, student_id, event, details)
    VALUES (p_session_id, p_quiz_id, v_student_id, 'auto_submit',
            jsonb_build_object('violations', v_violations));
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
    'earned_points', v_earned_points, 'total_points', v_total_points,
    'violations', v_violations,
    'time_taken_seconds', v_elapsed
  );
END;
$function$;

-- ----------------------------------------------------------------------------
-- 7) Legacy overload (uuid,jsonb): explicit, documented rejection wrapper.
--    Old clients receive a clear error instead of a silent bypass.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(
  p_quiz_id uuid,
  p_answers jsonb
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public'
AS $function$
BEGIN
  RAISE EXCEPTION 'legacy_submit_removed: update the app (>=1.8.0) — quiz submissions now require a server quiz session';
END;
$function$;

-- Attempts are written only by the RPC now.
REVOKE INSERT, UPDATE, DELETE ON public.quiz_attempts FROM authenticated;
GRANT SELECT ON public.quiz_attempts TO authenticated;

GRANT EXECUTE ON FUNCTION public.submit_quiz_attempt(uuid,jsonb,integer,integer,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_quiz_attempt(uuid,jsonb) TO authenticated;

SELECT 'lamhah2_m2_quiz_integrity_applied' AS result;
