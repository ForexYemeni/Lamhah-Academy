-- ============================================================
-- ROLLBACK: restore old (uuid) RETURNS void overload if needed.
-- This re-creates the OLD unsafe overload that was dropped by migration
-- 20261214020000_fix_admin_hard_delete_overload.sql.
-- Run ONLY if the new safe overload causes problems in production.
-- NOTE: this brings back PGRST203 ambiguity but restores binary compatibility.
-- ============================================================
CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_actor uuid := auth.uid();
BEGIN
  IF NOT (private.is_admin() OR private.staff_has_permission('manage_users')) THEN
    RAISE EXCEPTION 'insufficient_permissions: admin or manage_users required';
  END IF;
  IF p_user_id = v_actor THEN
    RAISE EXCEPTION 'cannot_delete_self';
  END IF;
  DELETE FROM auth.users WHERE id = p_user_id;
  PERFORM public.write_audit('user_hard_delete', 'auth.users', p_user_id::text, v_actor, NULL);
END;
$function$;

-- Grant execute to same roles as other overload
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid) TO authenticated, service_role;
NOTIFY pgrst, 'reload schema';
