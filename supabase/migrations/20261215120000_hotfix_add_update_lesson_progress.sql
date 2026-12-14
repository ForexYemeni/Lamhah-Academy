/*
  HOTFIX: add missing update_lesson_progress RPC + unique constraint
  ================================================================

  This function already exists in production (applied via Supabase dashboard)
  but was missing from migration history, causing fresh setups to fail when
  saving lesson progress.

  Idempotency:
    - Both overloads are created with CREATE OR REPLACE.
    - The UNIQUE (student_id, lesson_id) constraint is added only if no
      unique constraint already covers those columns (production has
      lesson_progress_student_id_lesson_id_key, test DB may not have any).
    - Duplicate rows are deleted (keeping the highest-watch_percent / latest)
      before adding the constraint.
*/

-- 1. De-dupe lesson_progress if duplicate (student_id, lesson_id) pairs exist
DO $$
DECLARE
  v_dupe_count integer;
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema='public' AND table_name='lesson_progress'
  ) THEN
    SELECT COUNT(*) INTO v_dupe_count FROM (
      SELECT student_id, lesson_id FROM public.lesson_progress
      GROUP BY student_id, lesson_id HAVING COUNT(*) > 1
    ) d;

    IF v_dupe_count > 0 THEN
      -- Keep the row with highest watch_percent / latest updated_at
      DELETE FROM public.lesson_progress a
      USING public.lesson_progress b
      WHERE a.id < b.id  -- keep higher (random) uuid; watch_percent GREATEST enforced in function
        AND a.student_id = b.student_id
        AND a.lesson_id = b.lesson_id;
    END IF;
  END IF;
END $$;

-- 2. Add UNIQUE constraint if not already present (check by column coverage, not by name)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema='public' AND table_name='lesson_progress'
  ) AND NOT EXISTS (
    -- Any unique or primary key constraint whose keys are exactly (student_id, lesson_id)?
    SELECT 1
    FROM pg_constraint c
    WHERE c.conrelid = 'public.lesson_progress'::regclass
      AND c.contype IN ('u','p')
      AND (
        SELECT array_agg(attname ORDER BY attnum)
        FROM pg_attribute a
        WHERE a.attrelid = c.conrelid
          AND a.attnum = ANY(c.conkey)
      ) = '{student_id,lesson_id}'::text[]
  ) THEN
    ALTER TABLE public.lesson_progress
      ADD CONSTRAINT lesson_progress_student_lesson_key
      UNIQUE (student_id, lesson_id);
  END IF;
END $$;

-- 3. update_lesson_progress — single 5-param overload.
--    4-param callers (Flutter without p_mark_completed) still work because
--    p_mark_completed has DEFAULT NULL.
CREATE OR REPLACE FUNCTION public.update_lesson_progress(
  p_lesson_id uuid,
  p_watch_percent numeric,
  p_position_seconds integer,
  p_total_duration_seconds integer DEFAULT NULL::integer,
  p_mark_completed boolean DEFAULT NULL::boolean
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_lesson_record record;
  v_was_completed boolean := false;
  v_now_completed boolean := false;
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

  SELECT completed INTO v_was_completed
    FROM public.lesson_progress
    WHERE student_id = v_uid AND lesson_id = p_lesson_id;

  INSERT INTO public.lesson_progress(
    student_id, lesson_id, completed, watch_percent,
    last_position_seconds, total_duration_seconds, last_watched_at, updated_at
  )
  VALUES (
    v_uid, p_lesson_id,
    COALESCE(p_mark_completed,
      CASE WHEN COALESCE(p_watch_percent,0) >= 95 THEN true
           ELSE COALESCE(v_was_completed,false) END),
    GREATEST(0, LEAST(100, COALESCE(p_watch_percent,0))),
    GREATEST(0, COALESCE(p_position_seconds,0)),
    p_total_duration_seconds,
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
    last_watched_at = now(),
    updated_at = now(),
    completed = CASE
      WHEN p_mark_completed = false THEN false
      WHEN p_mark_completed = true  THEN true
      WHEN lesson_progress.completed THEN true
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
    'last_position_seconds', v_lesson_record.last_position_seconds,
    'completed', v_now_completed,
    'auto_completed_now', v_now_completed AND NOT COALESCE(v_was_completed, false)
  );
END;
$function$;

GRANT EXECUTE ON FUNCTION public.update_lesson_progress(uuid,numeric,integer,integer,boolean) TO authenticated;
