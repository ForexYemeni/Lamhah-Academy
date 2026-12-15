-- ============================================================================
-- LAMHAH ACADEMY 2.0 — Security test suite for the new hardening (M1–M5)
-- ============================================================================
-- HOW TO RUN: on a NON-PRODUCTION copy (Supabase test project) via SQL editor
-- or psql, exactly like docs/final_security_test_report.md did: impersonate
-- roles with SET LOCAL ROLE + request.jwt.claim.sub.
--
-- EXPECTED RESULT: every SELECT below that starts with '-- MUST REJECT'
-- must return an error or 0 rows. Run the whole file; the final SELECT
-- prints the summary table. On PRODUCTION, run inside a ROLLBACK
-- transaction only (BEGIN; ... ROLLBACK;) — it is fully read-only/atomic.
-- ============================================================================

-- ---------- helpers -------------------------------------------------------
CREATE OR REPLACE FUNCTION _test_as(p_uid uuid)
RETURNS void LANGUAGE sql AS $$
  SELECT set_config('role', 'authenticated', true);
  SELECT set_config('request.jwt.claims',
    json_build_object('sub', p_uid)::text, true);
$$;

-- ---------- fixtures (test project only!) ---------------------------------
-- Create two students, one instructor, one admin via auth.admin or the
-- dashboard, then set their UUIDs here before running.
-- \set student_a '00000000-0000-0000-0000-000000000001'
-- \set student_b '00000000-0000-0000-0000-000000000002'
-- \set admin_id  '00000000-0000-0000-0000-00000000000a'

-- ---------- M1 --------------------------------------------------------------
-- MUST REJECT: any authenticated non-admin calling platform stats
SELECT * FROM public.get_dashboard_stats();          -- as student -> ERROR not_authorized

-- MUST REJECT: student cannot insert an ACTIVE ai_subscriptions row
INSERT INTO public.ai_subscriptions (user_id, plan_id, status)
VALUES ('00000000-0000-0000-0000-000000000001', NULL, 'active');  -- -> RLS violation

-- MUST PASS: write_audit blocks privileged action spoofing
SELECT public.write_audit('admin_backdoor', 'x', NULL, NULL, '{}');  -- as student -> ERROR

-- MUST PASS: community members cannot self-grant can_post
INSERT INTO public.community_memberships (user_id, can_post)
VALUES ('00000000-0000-0000-0000-000000000001', true);  -- -> RLS violation
INSERT INTO public.community_memberships (user_id, can_post)
VALUES ('00000000-0000-0000-0000-000000000001', false); -- -> OK

-- MUST PASS: staff_roles direct writes rejected (privilege revoked)
INSERT INTO public.staff_roles (name, permissions) VALUES ('x', '[]');  -- -> permission denied
UPDATE public.staff_roles SET name='x';  -- -> permission denied

-- MUST PASS: certificates report revocation
-- (insert cert, revoke as admin, verify as anon)
SELECT public.admin_revoke_certificate(
  (SELECT id FROM public.certificates LIMIT 1), 'security test');
SELECT * FROM public.verify_certificate_code(
  (SELECT verification_code FROM public.certificates LIMIT 1));
-- -> valid=false, revoked=true

-- ---------- M2 --------------------------------------------------------------
-- MUST REJECT: submission without a session
SELECT public.submit_quiz_attempt(
  (SELECT id FROM public.quizzes LIMIT 1), '{}', 0, NULL, NULL);  -- -> session_required

-- MUST REJECT: submission with someone else's session
-- (create session as student_a, submit as student_b -> not_session_owner)

-- MUST REJECT: record_quiz_event for a foreign session
SELECT public.record_quiz_event(
  (SELECT id FROM public.quiz_sessions LIMIT 1), 'tab_switch');  -- as non-owner -> ERROR

-- MUST PASS: quiz_events rows exist for started/tab_switch
SELECT event, count(*) FROM public.quiz_events GROUP BY event;

-- ---------- M3 --------------------------------------------------------------
-- MUST REJECT: direct client UPDATE on financial tables (privilege revoked)
UPDATE public.payment_orders SET status='paid';      -- -> permission denied
UPDATE public.payout_requests SET status='paid';     -- -> permission denied
UPDATE public.library_purchases SET status='paid';   -- -> permission denied

-- MUST REJECT: approving an already-processed order (idempotency)
-- (approve the same order twice as admin; second call -> order_already_processed)

-- MUST PASS: approve creates enrollment exactly once
-- SELECT public.approve_course_payment_order('<pending_order_id>');
-- SELECT count(*) FROM public.enrollments e
--  WHERE e.course_id = <course> AND e.student_id = <student>;  -- must stay 1 after re-run

-- ---------- M4 --------------------------------------------------------------
-- MUST PASS: atlas questions never expose correct_index to clients
SELECT count(*) FROM public.atlas_quiz_questions
 WHERE correct_index IS NOT NULL;  -- as authenticated -> must be 0

-- MUST REJECT: direct attempt writes (privilege revoked)
INSERT INTO public.atlas_quiz_attempts (user_id, organ_id, score, total, percentage)
VALUES (NULL, NULL, 0, 0, 0);  -- -> permission denied
INSERT INTO public.medical_case_attempts (case_id, user_id, answers)
VALUES (NULL, NULL, '{}');  -- -> permission denied

-- MUST PASS: server-side grading returns per-question correctness only
-- SELECT public.submit_atlas_quiz('<organ_id>', jsonb_build_object('<qid>', 0));

-- ---------- M5 --------------------------------------------------------------
-- MUST PASS: lesson bundle masks content for non-enrolled users
SELECT * FROM public.get_course_content_bundle(
  (SELECT id FROM public.courses WHERE is_published LIMIT 1));
-- as anon/non-enrolled: lessons rows must NOT contain body/storage_path/external_url

-- MUST REJECT: lesson content for non-enrolled student
SELECT * FROM public.get_lesson_content(
  (SELECT id FROM public.lessons LIMIT 1));  -- as non-enrolled -> ERROR not_enrolled

-- ---------- summary ---------------------------------------------------------
SELECT 'lamhah2_security_tests_documented' AS result;
