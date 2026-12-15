-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Migration M6: Post-apply verification (assertions)
-- ============================================================================
-- This migration makes NO schema changes. It asserts the combined state of
-- M1–M5 and FAILS LOUDLY (raised exception, db push reports failure for this
-- file) if any expected security state is missing on the live database.
--
-- It runs inside the deploy transaction, so a passing run is the deploy's
-- verification record; a failing run blocks the release report from lying.
-- ============================================================================

DO $verify$
DECLARE
  v_failures text := '';
  v_count    int := 0;
  v_missing  text;
BEGIN
  ------------------------------------------------------------------
  -- 1) New RPCs exist (public schema)
  ------------------------------------------------------------------
  FOREACH v_missing IN ARRAY ARRAY[
    'approve_course_payment_order','reject_payment_order',
    'process_library_purchase','process_payout_request',
    'record_quiz_event','get_quiz_attempt_questions',
    'admin_revoke_certificate','admin_restore_certificate',
    'admin_upsert_staff_role','admin_delete_staff_role',
    'submit_medical_case_quiz','submit_atlas_quiz',
    'staff_save_medical_case_questions','staff_save_atlas_question',
    'get_student_dashboard_stats','get_instructor_dashboard_stats',
    'get_admin_dashboard_stats','get_course_content_bundle',
    'get_lesson_content','get_course_lesson_counts'
  ] LOOP
    v_count := v_count + 1;
    IF NOT EXISTS (
      SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = v_missing
    ) THEN
      v_failures := v_failures || ' missing_rpc:' || v_missing;
    END IF;
  END LOOP;

  ------------------------------------------------------------------
  -- 2) Key RPCs are EXECUTABLE by authenticated clients
  ------------------------------------------------------------------
  FOREACH v_missing IN ARRAY ARRAY[
    'approve_course_payment_order(uuid,text)',
    'reject_payment_order(uuid,text)',
    'process_payout_request(uuid,text,text)',
    'record_quiz_event(uuid,text,jsonb)',
    'get_quiz_attempt_questions(uuid)',
    'submit_quiz_attempt(uuid,jsonb,integer,integer,uuid)',
    'submit_medical_case_quiz(uuid,jsonb)',
    'submit_atlas_quiz(uuid,jsonb)',
    'get_student_dashboard_stats()',
    'get_course_content_bundle(uuid)',
    'verify_certificate_code(text)'
  ] LOOP
    v_count := v_count + 1;
    IF NOT COALESCE(
      has_function_privilege('authenticated', 'public.' || v_missing, 'EXECUTE'),
      false) THEN
      v_failures := v_failures || ' not_executable:' || v_missing;
    END IF;
  END LOOP;

  ------------------------------------------------------------------
  -- 3) Client DML revoked on security-critical tables
  ------------------------------------------------------------------
  FOREACH v_missing IN ARRAY ARRAY[
    'payment_orders:UPDATE','payout_requests:UPDATE',
    'library_purchases:UPDATE',
    'quiz_attempts:INSERT','atlas_quiz_attempts:INSERT',
    'medical_case_attempts:INSERT','atlas_quiz_questions:INSERT',
    'staff_roles:INSERT'
  ] LOOP
    v_count := v_count + 1;
    IF COALESCE(
      has_table_privilege('authenticated',
        'public.' || split_part(v_missing, ':', 1),
        split_part(v_missing, ':', 2)),
      false) THEN
      v_failures := v_failures || ' privilege_not_revoked:' || v_missing;
    END IF;
  END LOOP;

  ------------------------------------------------------------------
  -- 4) New tables + RLS
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='public' AND table_name='quiz_events') THEN
    v_failures := v_failures || ' missing_table:quiz_events';
  ELSE
    IF NOT (SELECT relrowsecurity FROM pg_class c
            JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname='public' AND c.relname='quiz_events') THEN
      v_failures := v_failures || ' rls_off:quiz_events';
    END IF;
  END IF;

  v_count := v_count + 1;
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='private' AND table_name='atlas_answer_keys')
     OR NOT EXISTS (SELECT 1 FROM information_schema.tables
                 WHERE table_schema='private' AND table_name='medical_case_answer_keys') THEN
    v_failures := v_failures || ' missing_table:private_answer_keys';
  END IF;

  ------------------------------------------------------------------
  -- 5) Certificates revocation/signatory columns
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF (SELECT count(*) FROM information_schema.columns
      WHERE table_schema='public' AND table_name='certificates'
        AND column_name IN ('status','revoked_at','revoke_reason',
                            'signatory_name','signatory_role','credit_hours')) < 6 THEN
    v_failures := v_failures || ' missing_columns:certificates_revocation';
  END IF;

  ------------------------------------------------------------------
  -- 6) Quizzes/quiz_questions new columns
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF (SELECT count(*) FROM information_schema.columns
      WHERE table_schema='public' AND table_name='quizzes'
        AND column_name IN ('cooldown_minutes','question_pool_size')) < 2 THEN
    v_failures := v_failures || ' missing_columns:quizzes_integrity';
  END IF;

  ------------------------------------------------------------------
  -- 7) Data normalization: no legacy 'superadmin' role label left
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF EXISTS (SELECT 1 FROM information_schema.tables
             WHERE table_schema='public' AND table_name='profiles') THEN
    IF (SELECT count(*) FROM public.profiles WHERE role = 'superadmin') > 0 THEN
      v_failures := v_failures || ' data_role_unnormalized';
    END IF;
  END IF;

  ------------------------------------------------------------------
  -- 8) Atlas answer keys: no correct_index left exposed
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF (SELECT count(*) FROM public.atlas_quiz_questions
      WHERE correct_index IS NOT NULL) > 0 THEN
    v_failures := v_failures || ' data_atlas_answers_exposed';
  END IF;

  ------------------------------------------------------------------
  -- 9) ai_subscriptions insert policy closed
  ------------------------------------------------------------------
  v_count := v_count + 1;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='ai_subscriptions'
      AND policyname='ai_subs_insert_own'
      AND COALESCE(qual::text,'') || COALESCE(with_check::text,'')
          LIKE '%status%'
  ) THEN
    v_failures := v_failures || ' policy_open:ai_subs_insert_own';
  END IF;

  ------------------------------------------------------------------
  -- Verdict
  ------------------------------------------------------------------
  IF v_failures <> '' THEN
    RAISE EXCEPTION 'LAMHAH2_M6_VERIFICATION_FAILED:%', v_failures;
  END IF;

  RAISE NOTICE 'LAMHAH2_M6_VERIFICATION_PASSED — % security assertions OK', v_count;
END
$verify$;

SELECT 'lamhah2_m6_verification_applied' AS result;
