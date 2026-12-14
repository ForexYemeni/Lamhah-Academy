/*
  PRE-v3 PRODUCTION COMPATIBILITY PATCH
  =====================================
  Apply BEFORE 20261214030000_smart_user_deletion_system_v2.sql
           and BEFORE 20261215000000_v3_bugfixes_and_educational_hardening.sql

  This patch handles two production state quirks that would otherwise cause
  migrations v2/v3 to apply incompletely:

  1. quiz_sessions table already exists on production with an older schema
     (id, quiz_id, student_id, started_at, question_order, options_order, tab_switches,
      submitted, created_at). v3 uses CREATE TABLE IF NOT EXISTS, so it would skip
     creating the table, leaving the new columns missing. We ALTER the existing
     table to add v3 columns.

  2. courses.instructor_id and live_sessions.instructor_id are already nullable
     on production (from earlier migrations), but their FOREIGN KEYs still use
     ON DELETE NO ACTION (not SET NULL). v2's guard clause checks
     `is_nullable='NO'` which evaluates to FALSE, so v2 would SKIP replacing
     those FKs with ON DELETE SET NULL — breaking unassign/archive flows.
     We proactively replace the FKs here.
*/


-- ========== 1. Fix instructor FKs to use ON DELETE SET NULL ==========

DO $$
DECLARE r record;
BEGIN
  -- courses.instructor_id: replace FK with ON DELETE SET NULL (idempotent)
  IF EXISTS (
    SELECT 1 FROM information_schema.referential_constraints rc
    JOIN information_schema.table_constraints tc
      ON tc.constraint_name = rc.constraint_name AND tc.table_schema = rc.constraint_schema
    JOIN information_schema.key_column_usage kcu
      ON kcu.constraint_name = tc.constraint_name AND kcu.table_schema = tc.table_schema
    WHERE tc.table_schema='public' AND tc.table_name='courses'
      AND kcu.column_name='instructor_id'
      AND rc.delete_rule <> 'SET NULL'
  ) THEN
    -- Drop any existing FK on courses.instructor_id
    FOR r IN
      SELECT tc.constraint_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
        AND tc.table_schema='public' AND tc.table_name='courses'
        AND kcu.column_name='instructor_id'
    LOOP
      EXECUTE format('ALTER TABLE public.courses DROP CONSTRAINT IF EXISTS %I', r.constraint_name);
    END LOOP;
    ALTER TABLE public.courses
      ADD CONSTRAINT courses_instructor_id_fkey
      FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  -- live_sessions.instructor_id: same treatment
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema='public' AND table_name='live_sessions'
  ) AND EXISTS (
    SELECT 1 FROM information_schema.referential_constraints rc
    JOIN information_schema.table_constraints tc
      ON tc.constraint_name = rc.constraint_name AND tc.table_schema = rc.constraint_schema
    JOIN information_schema.key_column_usage kcu
      ON kcu.constraint_name = tc.constraint_name AND kcu.table_schema = tc.table_schema
    WHERE tc.table_schema='public' AND tc.table_name='live_sessions'
      AND kcu.column_name='instructor_id'
      AND rc.delete_rule <> 'SET NULL'
  ) THEN
    FOR r IN
      SELECT tc.constraint_name
      FROM information_schema.table_constraints tc
      JOIN information_schema.key_column_usage kcu
        ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
        AND tc.table_schema='public' AND tc.table_name='live_sessions'
        AND kcu.column_name='instructor_id'
    LOOP
      EXECUTE format('ALTER TABLE public.live_sessions DROP CONSTRAINT IF EXISTS %I', r.constraint_name);
    END LOOP;
    ALTER TABLE public.live_sessions ALTER COLUMN instructor_id DROP NOT NULL;
    ALTER TABLE public.live_sessions
      ADD CONSTRAINT live_sessions_instructor_id_fkey
      FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;


-- ========== 2. Extend existing quiz_sessions for v3 ==========

ALTER TABLE public.quiz_sessions
  ADD COLUMN IF NOT EXISTS server_start timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS client_start timestamptz,
  ADD COLUMN IF NOT EXISTS ip_address text,
  ADD COLUMN IF NOT EXISTS user_agent text,
  ADD COLUMN IF NOT EXISTS ended_at timestamptz,
  ADD COLUMN IF NOT EXISTS ended_by text,
  ADD COLUMN IF NOT EXISTS tab_switch_count integer NOT NULL DEFAULT 0;

-- Backfill server_start for any existing rows (column was just added with now())
UPDATE public.quiz_sessions SET server_start = started_at WHERE server_start < started_at;

-- RLS for quiz_sessions
ALTER TABLE public.quiz_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS quiz_sessions_own ON public.quiz_sessions;
CREATE POLICY quiz_sessions_own ON public.quiz_sessions
  FOR SELECT USING (student_id = auth.uid());

DROP POLICY IF EXISTS quiz_sessions_admin ON public.quiz_sessions;
CREATE POLICY quiz_sessions_admin ON public.quiz_sessions
  FOR ALL USING (private.is_admin() OR private.staff_has_permission('view_courses'));

GRANT SELECT, INSERT, UPDATE ON public.quiz_sessions TO authenticated;
