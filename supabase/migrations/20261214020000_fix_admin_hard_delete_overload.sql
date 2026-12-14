-- ============================================================
-- Fix PGRST203: remove admin_hard_delete_user overload ambiguity
-- ============================================================
-- Problem: two overloads of admin_hard_delete_user existed:
--   1) (p_user_id uuid) RETURNS void       [old, unsafe — deletes without blocker checks]
--   2) (p_user_id uuid, p_confirm boolean DEFAULT true) RETURNS jsonb  [new, safe — checks blockers]
-- When called with only p_user_id (as legacy callers do), PostgREST finds
-- TWO matching candidates and raises PGRST202/PGRST203 "ambiguous function".
--
-- Fix: DROP the old unsafe overload only. The new safe overload is kept;
-- it has p_confirm DEFAULT true so legacy callers that omit p_confirm
-- still work (p_confirm defaults to true), and callers that pass
-- p_confirm explicitly continue to work. The new function enforces all
-- safety checks (blocking data, permissions, cannot_delete_self) before
-- deletion.
-- ============================================================

DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);

-- Force PostgREST to reload its schema cache so the change is visible immediately
-- instead of waiting for the next poll interval (default 30s-60s in Supabase).
NOTIFY pgrst, 'reload schema';
