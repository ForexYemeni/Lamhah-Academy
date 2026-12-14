-- ============================================================
-- ROLLBACK PLAN for Smart User Deletion System v2
-- ============================================================
-- Run this ONLY if you need to fully revert the migration after deployment.
-- This rolls back: columns, constraints, functions, permissions.
-- It does NOT "undelete" any users that were already hard-deleted (those
-- are gone). Archived users stay archived — rollback only removes the
-- infrastructure (functions/columns/constraints), it does not reverse
-- business operations. To reactivate archived users after rollback, use
-- admin_reactivate_user BEFORE running this rollback.
-- ============================================================

-- 1. Drop all new functions (new + legacy alias)
DROP FUNCTION IF EXISTS public.admin_unassign_instructor_content(uuid);
DROP FUNCTION IF EXISTS public.admin_anonymize_user(uuid, text);
DROP FUNCTION IF EXISTS public.admin_get_user_dependencies(uuid);
DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid, boolean);
DROP FUNCTION IF EXISTS public.admin_archive_user(uuid, text);
DROP FUNCTION IF EXISTS public.admin_transfer_instructor_courses(uuid, uuid, text);
DROP FUNCTION IF EXISTS public.admin_reactivate_user(uuid, text, text);
DROP FUNCTION IF EXISTS public.admin_list_users();
-- v3 educational functions
DROP FUNCTION IF EXISTS public.start_quiz_attempt(uuid);
DROP FUNCTION IF EXISTS public.submit_quiz_attempt(uuid, jsonb, integer, integer, uuid);
DROP FUNCTION IF EXISTS public.submit_quiz_attempt(uuid, jsonb, integer, integer);
DROP FUNCTION IF EXISTS public.get_course_lesson_state(uuid);
DROP FUNCTION IF EXISTS public.check_course_ready_for_quiz(uuid);
-- Note: admin_hard_delete_user(uuid) was dropped by the migration;
-- we do NOT restore the old unsafe uuid-only overload.

-- 2. Restore courses.instructor_id NOT NULL + NO ACTION FK (original state)
-- First, assign any NULL instructor_ids to a default admin (CHANGE THIS UUID to your admin).
-- Example:
--   UPDATE public.courses SET instructor_id = '00000000-0000-0000-0000-000000000000'
--   WHERE instructor_id IS NULL;
--   UPDATE public.live_sessions SET instructor_id = '00000000-0000-0000-0000-000000000000'
--   WHERE instructor_id IS NULL;
-- Then drop the SET NULL FK and re-add NOT NULL + NO ACTION:
-- ALTER TABLE public.courses DROP CONSTRAINT IF EXISTS courses_instructor_id_fkey;
-- ALTER TABLE public.courses ALTER COLUMN instructor_id SET NOT NULL;
-- ALTER TABLE public.courses ADD CONSTRAINT courses_instructor_id_fkey
--   FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;
--
-- ALTER TABLE public.live_sessions DROP CONSTRAINT IF EXISTS live_sessions_instructor_id_fkey;
-- ALTER TABLE public.live_sessions ALTER COLUMN instructor_id SET NOT NULL;
-- ALTER TABLE public.live_sessions ADD CONSTRAINT live_sessions_instructor_id_fkey
--   FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;
--
-- NOTE: The SET NULL change was applied idempotently (only when columns were NOT NULL).
-- If production already had nullable instructor_id (which it does in most Supabase setups),
-- this step is a no-op on migration, so rollback should also be a no-op unless you
-- specifically want to enforce NOT NULL.

-- 3. Remove archive tracking columns from profiles
ALTER TABLE public.profiles DROP COLUMN IF EXISTS archived_at;
ALTER TABLE public.profiles DROP COLUMN IF EXISTS archived_by;
ALTER TABLE public.profiles DROP COLUMN IF EXISTS archive_reason;

-- 3b. Rollback v3 educational columns/tables
ALTER TABLE public.quizzes DROP COLUMN IF EXISTS shuffle_options;
ALTER TABLE public.quizzes DROP COLUMN IF EXISTS max_tab_switches;
ALTER TABLE public.quizzes DROP COLUMN IF EXISTS auto_submit_on_tab_switch;
ALTER TABLE public.courses DROP COLUMN IF EXISTS sequential_lock;
ALTER TABLE public.courses DROP COLUMN IF EXISTS prevent_seek;
ALTER TABLE public.lessons DROP COLUMN IF EXISTS is_required;
ALTER TABLE public.lessons DROP COLUMN IF EXISTS periodic_quiz_question_id;
ALTER TABLE public.lessons DROP COLUMN IF EXISTS periodic_quiz_interval_seconds;
DROP TABLE IF EXISTS public.quiz_sessions CASCADE;

-- 4. Revoke EXECUTE from public/authenticated on dropped functions (automatic on DROP)

-- 5. Notify PostgREST to reload schema
NOTIFY pgrst, 'reload schema';

-- ============================================================
-- NOTES
-- ============================================================
-- - Hard-deleted users: CANNOT be restored (auth.users + profile + personal data
--   removed by CASCADE). You must restore from a database backup taken before the
--   deletion if needed.
-- - Archived users: their profiles remain with full_name='مستخدم محذوف', phone=NULL,
--   avatar_path=NULL, account_status='archived'. If you roll back WITHOUT
--   reactivating them first, the admin_anonymize_user function is gone so you'll
--   need to manually UPDATE profiles and auth.users to restore PII from backups.
-- - Unassigned courses: if you unassigned courses (instructor_id=NULL) and then
--   roll back, those courses remain with instructor_id=NULL (which is legal in
--   the old schema only if the column is nullable). If you restore NOT NULL, you
--   must first assign them to a valid instructor as shown in step 2.
-- - Audit logs: remain intact (write_audit calls inserted rows that are not
--   removed by rolling back functions).
-- - Financial records (payment_orders, certificates, wallet_transactions,
--   library_purchases, payout_requests) are untouched by both the migration
--   and this rollback.
