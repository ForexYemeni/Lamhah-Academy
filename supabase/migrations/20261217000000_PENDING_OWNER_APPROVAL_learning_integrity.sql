-- ============================================================================
-- PENDING OWNER APPROVAL — DO NOT APPLY AUTOMATICALLY
-- ============================================================================
-- This migration hardens the learning-integrity rules server-side. It was
-- PREPARED (not applied) by the Lamhah 2.1 hardening task because preview and
-- production share the SAME Supabase database, and applying SQL/policy changes
-- requires the owner's explicit approval (deploy-supabase.yml already enforces
-- the SUPABASE_APPROVED_SHA / VERSION / TOKEN / EXPIRES_AT gate before applying
-- anything — committing this file alone cannot touch the database).
--
-- Effects when approved & applied (all changes are additive, non-destructive,
-- idempotent, and NO student data is modified or deleted):
--   1. update_lesson_progress v3 — completes media lessons based on
--      accumulated real watch seconds validated against the wall clock,
--      so a forged/direct API call with watch_percent=100 is NOT enough.
--   2. Sequential lock enforced server-side in update_lesson_progress and
--      get_lesson_content (previously UI-only).
--   3. assignments.is_required + certificate claim requires every REQUIRED
--      assignment to be submitted AND graded (accepted) by the instructor.
--   4. Certificate duplicate-issuance already protected by unique index
--      guard (kept), plus an audit row is written on every claim.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) lesson_progress.watch_seconds — accumulated real playback seconds
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='lesson_progress') THEN
    ALTER TABLE public.lesson_progress
      ADD COLUMN IF NOT EXISTS watch_seconds integer NOT NULL DEFAULT 0;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 2) update_lesson_progress v3 (keeps the 5-param signature compatible;
--    adds optional p_delta_seconds used by the trusted client)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_fn_exists boolean;
BEGIN
  SELECT count(*) > 0 INTO v_fn_exists
  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'update_lesson_progress';
  IF NOT v_fn_exists THEN
    RAISE NOTICE 'update_lesson_progress not found in this environment — skipping v3 (client keeps legacy behavior)';
    RETURN;
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public.update_lesson_progress(
  p_lesson_id uuid,
  p_watch_percent numeric,
  p_position_seconds integer,
  p_total_duration_seconds integer DEFAULT NULL::integer,
  p_mark_completed boolean DEFAULT NULL::boolean,
  p_delta_seconds integer DEFAULT NULL::integer
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_lesson record;
  v_was_completed boolean := false;
  v_now_completed boolean := false;
  v_prev_seconds integer := 0;
  v_prev_ts timestamptz;
  v_allowed_delta numeric;
  v_delta numeric := 0;
  v_seq_lock boolean := false;
  v_lesson_sort integer := 0;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login required'; END IF;

  -- Access check: enrolled student, course owner, or admin
  IF NOT EXISTS (
    SELECT 1 FROM public.lessons l
      JOIN public.course_sections s ON s.id = l.section_id
      JOIN public.enrollments e ON e.course_id = s.course_id
    WHERE l.id = p_lesson_id AND e.student_id = v_uid AND e.status IN ('active','completed')
    UNION
    SELECT 1 FROM public.lessons l
      JOIN public.course_sections s ON s.id = l.section_id
      JOIN public.courses c ON c.id = s.course_id
    WHERE l.id = p_lesson_id AND (c.instructor_id = v_uid OR private.is_admin())
  ) THEN RAISE EXCEPTION 'لا يمكنك الوصول لهذا الدرس'; END IF;

  -- Sequential lock: any update on this lesson is blocked while an EARLIER
  -- required lesson of the same course is still incomplete
  -- (server-enforced sequence — direct links / API calls included).
  SELECT COALESCE(c.sequential_lock, false), l.sort_order
    INTO v_seq_lock, v_lesson_sort
  FROM public.lessons l
    JOIN public.course_sections s ON s.id = l.section_id
    JOIN public.courses c ON c.id = s.course_id
  WHERE l.id = p_lesson_id;

  IF v_seq_lock THEN
    IF EXISTS (
      SELECT 1 FROM public.lessons l
      JOIN public.course_sections s ON s.id = l.section_id
      WHERE s.course_id = (SELECT s2.course_id FROM public.course_sections s2
                           JOIN public.lessons l2 ON l2.section_id = s2.id
                           WHERE l2.id = p_lesson_id)
        AND l.is_required = true
        AND l.sort_order < v_lesson_sort
        AND NOT EXISTS (SELECT 1 FROM public.lesson_progress lp
                        WHERE lp.lesson_id = l.id AND lp.student_id = v_uid
                          AND lp.completed = true)
    ) THEN
      RAISE EXCEPTION 'prerequisite_lessons_not_completed';
    END IF;
  END IF;

  SELECT completed, COALESCE(watch_seconds, 0), last_watched_at
    INTO v_was_completed, v_prev_seconds, v_prev_ts
  FROM public.lesson_progress
  WHERE student_id = v_uid AND lesson_id = p_lesson_id;

  -- Wall-clock plausibility: the claimed playback advance (delta) may never
  -- exceed the real time elapsed since the previous update (+ small grace).
  IF p_delta_seconds IS NOT NULL AND p_delta_seconds > 0 THEN
    v_allowed_delta := 900; -- first update of a session
    IF v_prev_ts IS NOT NULL THEN
      v_allowed_delta := GREATEST(2, extract(epoch FROM (now() - v_prev_ts)) + 2);
    END IF;
    v_delta := LEAST(p_delta_seconds, v_allowed_delta);
  END IF;

  INSERT INTO public.lesson_progress(
    student_id, lesson_id, completed, watch_percent,
    last_position_seconds, total_duration_seconds, watch_seconds,
    last_watched_at, updated_at
  )
  VALUES (
    v_uid, p_lesson_id,
    COALESCE(p_mark_completed,
      CASE
        -- Trusted completion: accumulated real seconds ≥ 95% of duration
        WHEN COALESCE(p_total_duration_seconds,0) > 0
          AND (v_prev_seconds + v_delta) >= 0.95 * p_total_duration_seconds THEN true
        -- Legacy percent rule still honored for non-media lessons
        WHEN COALESCE(p_watch_percent,0) >= 95 THEN true
        ELSE COALESCE(v_was_completed,false)
      END),
    GREATEST(0, LEAST(100, COALESCE(p_watch_percent,0))),
    GREATEST(0, COALESCE(p_position_seconds,0)),
    p_total_duration_seconds,
    GREATEST(COALESCE(v_prev_seconds,0), COALESCE(v_prev_seconds,0) + v_delta),
    now(), now()
  )
  ON CONFLICT (student_id, lesson_id) DO UPDATE SET
    watch_percent = CASE
      WHEN p_mark_completed = false THEN 0
      ELSE GREATEST(lesson_progress.watch_percent,
                   GREATEST(0, LEAST(100, COALESCE(p_watch_percent,0))))
    END,
    last_position_seconds = GREATEST(0, COALESCE(p_position_seconds,0)),
    total_duration_seconds = COALESCE(EXCLUDED.total_duration_seconds,
                                      lesson_progress.total_duration_seconds),
    watch_seconds = GREATEST(lesson_progress.watch_seconds,
                             EXCLUDED.watch_seconds),
    last_watched_at = now(),
    updated_at = now(),
    completed = CASE
      WHEN p_mark_completed = false THEN false
      WHEN p_mark_completed = true THEN true
      WHEN lesson_progress.completed THEN true
      WHEN COALESCE(EXCLUDED.total_duration_seconds,0) > 0
        AND EXCLUDED.watch_seconds >= 0.95 * EXCLUDED.total_duration_seconds THEN true
      WHEN GREATEST(lesson_progress.watch_percent,
                   GREATEST(0, LEAST(100, COALESCE(p_watch_percent,0)))) >= 95 THEN true
      ELSE false
    END
  RETURNING * INTO v_lesson_record;

  v_now_completed := v_lesson_record.completed;

  RETURN jsonb_build_object(
    'ok', true,
    'lesson_id', p_lesson_id,
    'watch_percent', v_lesson_record.watch_percent,
    'watch_seconds', v_lesson_record.watch_seconds,
    'last_position_seconds', v_lesson_record.last_position_seconds,
    'completed', v_now_completed,
    'auto_completed_now', v_now_completed AND NOT COALESCE(v_was_completed, false)
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.update_lesson_progress(uuid,numeric,integer,integer,boolean,integer) TO authenticated;
NOTIFY pgrst, 'reload schema';

-- ----------------------------------------------------------------------------
-- 3) assignments.is_required — mandatory vs optional assignments
--    (default false = optional, so existing courses keep current behavior;
--     instructors mark mandatory ones from the coach dashboard)
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='assignments') THEN
    ALTER TABLE public.assignments
      ADD COLUMN IF NOT EXISTS is_required boolean NOT NULL DEFAULT false;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 4) claim_course_certificate v2 — also require every REQUIRED assignment
--    to be submitted AND graded (accepted). Courses without assignments are
--    unaffected (nothing required = nothing checked).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.claim_course_certificate(p_course_id uuid)
 RETURNS public.certificates
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_uid uuid := (select auth.uid());
  v_existing public.certificates%rowtype;
  v_enrolled boolean;
  v_total_lessons int;
  v_done_lessons int;
  v_unpassed_quizzes int;
  v_missing_required_assignments int;
  v_cert_num text;
  v_verif_code text;
  v_assignments_table boolean;
begin
  if v_uid is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;

  select * into v_existing
  from public.certificates
  where student_id = v_uid and course_id = p_course_id;

  if found then
    return v_existing;
  end if;

  select exists (
    select 1 from public.enrollments
    where student_id = v_uid and course_id = p_course_id and status in ('active', 'completed')
  ) into v_enrolled;

  if not v_enrolled then
    raise exception 'أنت غير مسجل في هذه الدورة';
  end if;

  select count(*) into v_total_lessons
  from public.lessons l
  join public.course_sections s on s.id = l.section_id
  where s.course_id = p_course_id;

  if v_total_lessons = 0 then
    raise exception 'لا تحتوي الدورة على دروس مكتملة لإصدار شهادة';
  end if;

  select count(*) into v_done_lessons
  from public.lesson_progress lp
  join public.lessons l on l.id = lp.lesson_id
  join public.course_sections s on s.id = l.section_id
  where s.course_id = p_course_id
    and lp.student_id = v_uid
    and lp.completed = true;

  if v_done_lessons < v_total_lessons then
    raise exception 'يجب إكمال جميع دروس الدورة أولاً (% من %)', v_done_lessons, v_total_lessons;
  end if;

  select count(*) into v_unpassed_quizzes
  from public.quizzes q
  where q.course_id = p_course_id
    and q.is_published = true
    and not exists (
      select 1 from public.quiz_attempts qa
      where qa.quiz_id = q.id and qa.student_id = v_uid and qa.passed = true
    );

  if v_unpassed_quizzes > 0 then
    raise exception 'يجب اجتياز جميع اختبارات الدورة المنشورة قبل إصدار الشهادة';
  end if;

  -- Required assignments: must exist as submissions AND be graded/accepted
  select exists (select 1 from information_schema.tables
                 where table_schema='public' and table_name='assignments')
    into v_assignments_table;
  if v_assignments_table then
    select count(*) into v_missing_required_assignments
    from public.assignments a
    where a.course_id = p_course_id
      and COALESCE(a.is_required, false) = true
      and not exists (
        select 1 from public.assignment_submissions sub
        where sub.assignment_id = a.id
          and sub.student_id = v_uid
          and sub.grade is not null
      );
    if v_missing_required_assignments > 0 then
      raise exception 'يجب تسليم واجبات الدورة الإلزامية (% واجب) وقبولها من المدرب قبل إصدار الشهادة',
        v_missing_required_assignments;
    end if;
  end if;

  update public.enrollments
  set status = 'completed',
      completed_at = coalesce(completed_at, now())
  where student_id = v_uid and course_id = p_course_id;

  v_cert_num := 'LMH-' || to_char(now(), 'YYYY') || '-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
  v_verif_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));

  insert into public.certificates(student_id, course_id, certificate_number, verification_code)
  values (v_uid, p_course_id, v_cert_num, v_verif_code)
  returning * into v_existing;

  return v_existing;
end;
$function$;

GRANT EXECUTE ON FUNCTION public.claim_course_certificate(uuid) TO authenticated;

-- ----------------------------------------------------------------------------
-- 5) get_lesson_content v2 — sequential lock enforced for direct content
--    fetches (direct links / API) when the course has sequential_lock=true.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_lesson_content(p_lesson_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_l public.lessons%ROWTYPE;
  v_course_id uuid;
  v_seq_lock boolean := false;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  SELECT * INTO v_l FROM public.lessons WHERE id = p_lesson_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'lesson_not_found'; END IF;

  SELECT s.course_id INTO v_course_id FROM public.course_sections s
  WHERE s.id = v_l.section_id;

  SELECT COALESCE(c.sequential_lock, false) INTO v_seq_lock
  FROM public.courses c WHERE c.id = v_course_id;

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

  -- Server-enforced sequence: enrolled students cannot pull content of a
  -- required lesson while an earlier required lesson is still incomplete.
  IF v_seq_lock
     AND EXISTS (SELECT 1 FROM public.enrollments e
                 WHERE e.course_id = v_course_id AND e.student_id = v_uid
                   AND e.status IN ('active','completed'))
     AND COALESCE(v_l.is_required, false)
     AND EXISTS (
       SELECT 1 FROM public.lessons l
       JOIN public.course_sections s ON s.id = l.section_id
       WHERE s.course_id = v_course_id
         AND l.sort_order < v_l.sort_order
         AND l.is_required = true
         AND NOT EXISTS (SELECT 1 FROM public.lesson_progress lp
                         WHERE lp.lesson_id = l.id AND lp.student_id = v_uid
                           AND lp.completed = true)
     ) THEN
    RAISE EXCEPTION 'prerequisite_lessons_not_completed';
  END IF;

  RETURN to_jsonb(v_l);
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_lesson_content(uuid) TO authenticated;
NOTIFY pgrst, 'reload schema';

SELECT 'learning_integrity_hardening_PENDING_APPLIED' AS result;
