-- Fix missing PostgreSQL table-level GRANTs on tables where RLS was already configured
-- (notifications, announcements, assignments, assignment_submissions, audit_logs, certificate_verifications)
-- and ensure anon can evaluate private.is_admin() in public-readable RLS policies.

GRANT USAGE ON SCHEMA private TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.is_admin() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.is_active_instructor() TO anon, authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notifications TO authenticated;

GRANT SELECT ON TABLE public.announcements TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.announcements TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.assignments TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.assignment_submissions TO authenticated;

GRANT SELECT, INSERT ON TABLE public.audit_logs TO authenticated;

GRANT SELECT, INSERT ON TABLE public.certificate_verifications TO authenticated;

NOTIFY pgrst, 'reload schema';
