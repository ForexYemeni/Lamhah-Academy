-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M4: Medical & Atlas — server-side grading
-- ============================================================================
-- Problem (confirmed): correct answers were readable by every client BEFORE
-- submitting:
--   * atlas_quiz_questions.correct_index with policy USING(true) + GRANT
--     SELECT to anon/authenticated (phase3:300,315) — anyone could fetch keys.
--   * medical_cases.questions jsonb embeds correct_index/correct_text/
--     explanation inside the public row (medical_cases_page.dart:683/825
--     grades client-side and writes its own score into medical_case_attempts).
--
-- Fix:
--   1. Answer keys MOVE to schema 'private' (no client grants):
--        private.medical_case_answer_keys (case_id, question_idx)
--        private.atlas_answer_keys (question_id)
--   2. BEFORE INSERT/UPDATE triggers auto-extract the answer fields into the
--      private tables and strip them from the public columns — future admin
--      edits that include answers keep working (UI untouched) but answers
--      never persist in a client-readable location.
--   3. Existing data is backfilled (copy → strip).
--   4. Grading RPCs: submit_medical_case_quiz / submit_atlas_quiz grade on
--      the server and write the attempt rows; per-question correctness is
--      returned only AFTER submission (keeps the post-submit review UI).
--   5. Direct client writes to attempts are revoked (RPC-only).
--   6. Staff save RPCs for questions (guarded) for future editor UIs.
--
-- Rollback: docs/sql/rollback_lamhah2.md (section M4).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1) Private answer-key stores
-- ----------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS private;

CREATE TABLE IF NOT EXISTS private.medical_case_answer_keys (
  case_id uuid NOT NULL REFERENCES public.medical_cases(id) ON DELETE CASCADE,
  question_idx integer NOT NULL CHECK (question_idx >= 0),
  correct_index integer,
  correct_text text,
  explanation text,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (case_id, question_idx)
);

CREATE TABLE IF NOT EXISTS private.atlas_answer_keys (
  question_id uuid NOT NULL REFERENCES public.atlas_quiz_questions(id) ON DELETE CASCADE,
  correct_index integer NOT NULL CHECK (correct_index >= 0),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (question_id)
);

REVOKE ALL ON private.medical_case_answer_keys FROM anon, authenticated;
REVOKE ALL ON private.atlas_answer_keys FROM anon, authenticated;

-- ----------------------------------------------------------------------------
-- 2) Atlas column relax + triggers
-- ----------------------------------------------------------------------------
ALTER TABLE public.atlas_quiz_questions ALTER COLUMN correct_index DROP NOT NULL;

CREATE OR REPLACE FUNCTION private.trg_atlas_strip_answers()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private' AS $$
BEGIN
  IF NEW.correct_index IS NOT NULL THEN
    INSERT INTO private.atlas_answer_keys(question_id, correct_index)
    VALUES (NEW.id, NEW.correct_index)
    ON CONFLICT (question_id) DO UPDATE
      SET correct_index = EXCLUDED.correct_index, updated_at = now();
    NEW.correct_index := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_atlas_strip_answers ON public.atlas_quiz_questions;
CREATE TRIGGER trg_atlas_strip_answers
  BEFORE INSERT OR UPDATE OF correct_index ON public.atlas_quiz_questions
  FOR EACH ROW EXECUTE FUNCTION private.trg_atlas_strip_answers();

-- ----------------------------------------------------------------------------
-- 3) Medical cases: extract + strip answers inside the questions jsonb
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION private.trg_medical_strip_answers()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private' AS $$
DECLARE
  el jsonb;
  i int := 0;
  v_out jsonb := '[]'::jsonb;
BEGIN
  IF NEW.questions IS NULL OR jsonb_typeof(NEW.questions) <> 'array' THEN
    RETURN NEW;
  END IF;

  FOR el IN SELECT * FROM jsonb_array_elements(NEW.questions)
  LOOP
    IF el ? 'correct_index' OR el ? 'correct_text' OR el ? 'explanation' THEN
      INSERT INTO private.medical_case_answer_keys
        (case_id, question_idx, correct_index, correct_text, explanation)
      VALUES (NEW.id, i,
              NULLIF(el->>'correct_index','')::integer,
              NULLIF(el->>'correct_text',''),
              NULLIF(el->>'explanation',''))
      ON CONFLICT (case_id, question_idx) DO UPDATE
        SET correct_index = EXCLUDED.correct_index,
            correct_text  = EXCLUDED.correct_text,
            explanation   = EXCLUDED.explanation,
            updated_at    = now();
      el := el - 'correct_index' - 'correct_text' - 'explanation';
    END IF;
    v_out := v_out || jsonb_build_array(el);
    i := i + 1;
  END LOOP;

  NEW.questions := v_out;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_medical_strip_answers ON public.medical_cases;
CREATE TRIGGER trg_medical_strip_answers
  BEFORE INSERT OR UPDATE OF questions ON public.medical_cases
  FOR EACH ROW EXECUTE FUNCTION private.trg_medical_strip_answers();

-- ----------------------------------------------------------------------------
-- 4) Backfill existing data (copy answers to private, strip from public)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  r RECORD;
  el jsonb; i int; v_out jsonb;
BEGIN
  -- Atlas
  FOR r IN SELECT id, correct_index FROM public.atlas_quiz_questions
           WHERE correct_index IS NOT NULL
  LOOP
    INSERT INTO private.atlas_answer_keys(question_id, correct_index)
    VALUES (r.id, r.correct_index)
    ON CONFLICT (question_id) DO NOTHING;
  END LOOP;
  UPDATE public.atlas_quiz_questions SET correct_index = NULL WHERE correct_index IS NOT NULL;

  -- Medical cases
  FOR r IN SELECT id, questions FROM public.medical_cases
           WHERE questions IS NOT NULL AND jsonb_typeof(questions) = 'array'
  LOOP
    i := 0; v_out := '[]'::jsonb;
    FOR el IN SELECT * FROM jsonb_array_elements(r.questions)
    LOOP
      IF el ? 'correct_index' OR el ? 'correct_text' OR el ? 'explanation' THEN
        INSERT INTO private.medical_case_answer_keys
          (case_id, question_idx, correct_index, correct_text, explanation)
        VALUES (r.id, i,
                NULLIF(el->>'correct_index','')::integer,
                NULLIF(el->>'correct_text',''),
                NULLIF(el->>'explanation',''))
        ON CONFLICT (case_id, question_idx) DO NOTHING;
        el := el - 'correct_index' - 'correct_text' - 'explanation';
      END IF;
      v_out := v_out || jsonb_build_array(el);
      i := i + 1;
    END LOOP;
    UPDATE public.medical_cases SET questions = v_out WHERE id = r.id;
  END LOOP;
END $$;

-- ----------------------------------------------------------------------------
-- 5) Grading RPCs
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.submit_medical_case_quiz(
  p_case_id uuid,
  p_answers jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_case public.medical_cases%ROWTYPE;
  v_total int := 0;
  v_score int := 0;
  v_key private.medical_case_answer_keys%ROWTYPE;
  v_el jsonb;
  v_idx int := 0;
  v_ans jsonb;
  v_per jsonb := '[]'::jsonb;
  v_pct numeric;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;
  SELECT * INTO v_case FROM public.medical_cases WHERE id = p_case_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'case_not_found'; END IF;
  IF v_case.status <> 'published' AND NOT (private.is_admin()
     OR private.staff_has_permission('review_medical_cases')) THEN
    RAISE EXCEPTION 'case_not_published';
  END IF;
  IF v_case.questions IS NULL OR jsonb_typeof(v_case.questions) <> 'array' THEN
    RAISE EXCEPTION 'case_has_no_quiz';
  END IF;

  FOR v_el IN SELECT * FROM jsonb_array_elements(v_case.questions)
  LOOP
    v_total := v_total + 1;
    v_ans := COALESCE(
      CASE WHEN jsonb_typeof(p_answers) = 'array'
           THEN p_answers -> v_idx ELSE p_answers -> v_idx::text END,
      p_answers -> (v_idx)::text
    );
    SELECT * INTO v_key FROM private.medical_case_answer_keys
     WHERE case_id = p_case_id AND question_idx = v_idx;
    IF v_key.correct_index IS NOT NULL AND v_ans IS NOT NULL
       AND (CASE WHEN jsonb_typeof(v_ans)='number' THEN (v_ans::text)::int
                 WHEN jsonb_typeof(v_ans)='string' THEN NULLIF(v_ans #>> '{}','')::int
                 ELSE NULL END) = v_key.correct_index THEN
      v_score := v_score + 1;
      v_per := v_per || jsonb_build_array(jsonb_build_object('idx', v_idx, 'correct', true));
    ELSE
      v_per := v_per || jsonb_build_array(jsonb_build_object('idx', v_idx, 'correct', false));
    END IF;
    v_idx := v_idx + 1;
  END LOOP;

  v_pct := CASE WHEN v_total > 0 THEN round(v_score::numeric * 100 / v_total, 2) ELSE 0 END;

  -- Upsert keeping the BEST attempt (history preserved; row is per case+user)
  INSERT INTO public.medical_case_attempts
    (case_id, user_id, answers, score, total_questions, percentage, completed, completed_at)
  VALUES (p_case_id, v_uid, COALESCE(p_answers, '{}'::jsonb), v_score, v_total, v_pct, true, now())
  ON CONFLICT (case_id, user_id) DO UPDATE
    SET score = GREATEST(public.medical_case_attempts.score, EXCLUDED.score),
        total_questions = EXCLUDED.total_questions,
        percentage = GREATEST(public.medical_case_attempts.percentage, EXCLUDED.percentage),
        answers = EXCLUDED.answers,
        completed = true,
        completed_at = COALESCE(public.medical_case_attempts.completed_at, EXCLUDED.completed_at);

  RETURN jsonb_build_object('score', v_score, 'total', v_total,
                            'percentage', v_pct, 'per_question', v_per);
END;
$function$;

CREATE OR REPLACE FUNCTION public.submit_atlas_quiz(
  p_organ_id uuid,
  p_answers jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_total int := 0;
  v_score int := 0;
  v_q RECORD;
  v_ans jsonb;
  v_per jsonb := '[]'::jsonb;
  v_pct numeric;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'login_required'; END IF;

  FOR v_q IN
    SELECT q.id, k.correct_index
    FROM public.atlas_quiz_questions q
    JOIN private.atlas_answer_keys k ON k.question_id = q.id
    WHERE q.organ_id = p_organ_id
    ORDER BY q.sort_order
  LOOP
    v_total := v_total + 1;
    v_ans := COALESCE(
      CASE WHEN jsonb_typeof(p_answers) = 'array' THEN NULL
           ELSE p_answers -> v_q.id::text END,
      CASE WHEN jsonb_typeof(p_answers) = 'array'
           THEN p_answers -> ((SELECT row_number - 1 FROM (
                 SELECT row_number() OVER (ORDER BY sort_order) - 1 AS row_number, id
                 FROM public.atlas_quiz_questions WHERE organ_id = p_organ_id) n
                 WHERE n.id = v_q.id)) END
    );
    IF v_ans IS NOT NULL AND jsonb_typeof(v_ans) = 'number'
       AND (v_ans::text)::int = v_q.correct_index THEN
      v_score := v_score + 1;
      v_per := v_per || jsonb_build_array(jsonb_build_object('id', v_q.id, 'correct', true));
    ELSE
      v_per := v_per || jsonb_build_array(jsonb_build_object('id', v_q.id, 'correct', false));
    END IF;
  END LOOP;

  v_pct := CASE WHEN v_total > 0 THEN round(v_score::numeric * 100 / v_total, 2) ELSE 0 END;

  -- Append-only history: every attempt keeps its own row
  INSERT INTO public.atlas_quiz_attempts (user_id, organ_id, score, total, percentage, completed_at)
  VALUES (v_uid, p_organ_id, v_score, v_total, v_pct, now());

  RETURN jsonb_build_object('score', v_score, 'total', v_total,
                            'percentage', v_pct, 'per_question', v_per);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 6) Staff save RPCs (answers allowed here; triggers route them to private)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.staff_save_medical_case_questions(
  p_case_id uuid,
  p_questions jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private'
AS $function$
DECLARE
  v_creator uuid;
BEGIN
  SELECT created_by INTO v_creator FROM public.medical_cases WHERE id = p_case_id;
  IF NOT (private.is_admin()
          OR private.staff_has_permission('review_medical_cases')
          OR private.staff_has_permission('publish_medical_cases')
          OR v_creator = auth.uid()) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;
  IF p_questions IS NULL OR jsonb_typeof(p_questions) <> 'array' THEN
    RAISE EXCEPTION 'questions_must_be_array';
  END IF;
  UPDATE public.medical_cases SET questions = p_questions, updated_at = now()
   WHERE id = p_case_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'case_not_found'; END IF;
  PERFORM public.write_audit('staff_medical_questions_saved', 'medical_cases',
    p_case_id::text, NULL, jsonb_build_object('count', jsonb_array_length(p_questions)));
  RETURN jsonb_build_object('ok', true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.staff_save_atlas_question(
  p_organ_id uuid,
  p_question text,
  p_options jsonb,
  p_correct_index integer,
  p_sort_order integer DEFAULT 0,
  p_question_id uuid DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public, private'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('review_medical_cases')) THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;
  IF p_correct_index IS NULL OR p_correct_index < 0 THEN
    RAISE EXCEPTION 'correct_index_required';
  END IF;

  IF p_question_id IS NULL THEN
    INSERT INTO public.atlas_quiz_questions (organ_id, question, options, correct_index, sort_order)
    VALUES (p_organ_id, p_question, p_options, p_correct_index, p_sort_order)
    RETURNING id INTO v_id;
  ELSE
    UPDATE public.atlas_quiz_questions
       SET question = p_question, options = p_options,
           correct_index = p_correct_index, sort_order = p_sort_order
     WHERE id = p_question_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'question_not_found'; END IF;
    v_id := p_question_id;
  END IF;
  RETURN jsonb_build_object('ok', true, 'id', v_id);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 7) Attempts/questions become RPC-written (clients keep read access)
-- ----------------------------------------------------------------------------
REVOKE INSERT, UPDATE, DELETE ON public.medical_case_attempts FROM authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.atlas_quiz_attempts FROM authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.atlas_quiz_questions FROM authenticated;
-- SELECT stays (questions no longer contain answers).
GRANT SELECT ON public.medical_case_attempts, public.atlas_quiz_attempts,
                public.atlas_quiz_questions TO authenticated;

GRANT EXECUTE ON FUNCTION public.submit_medical_case_quiz(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_atlas_quiz(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.staff_save_medical_case_questions(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.staff_save_atlas_question(uuid,text,jsonb,integer,integer,uuid) TO authenticated;

SELECT 'lamhah2_m4_medical_atlas_grading_applied' AS result;
