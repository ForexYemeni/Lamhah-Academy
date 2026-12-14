/*
  Hotfix M06: Remove update_lesson_progress overload ambiguity
  =============================================================
  Two overloads of update_lesson_progress existed:
    (uuid, numeric, integer, integer)            -> wrapper delegating to the 5-param version
    (uuid, numeric, integer, integer, boolean)   -> full implementation
  When Flutter called with 4 named parameters, PostgREST (PGRST203) could not
  choose between them because the 5-param version provides DEFAULT NULL for
  p_mark_completed, so it also matched a 4-param call.
  Fix: drop the 4-parameter wrapper. The 5-parameter version keeps DEFAULT NULL
  for both p_total_duration_seconds and p_mark_completed, so 3/4/5-param calls
  all resolve unambiguously.
*/

DROP FUNCTION IF EXISTS public.update_lesson_progress(uuid, numeric, integer, integer);

NOTIFY pgrst, 'reload schema';

SELECT 'm06_lesson_progress_overload_fix_applied' s;
