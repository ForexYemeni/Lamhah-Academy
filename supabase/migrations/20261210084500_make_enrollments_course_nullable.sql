-- enrollments.course_id was NOT NULL; ON DELETE SET NULL couldn't work, blocking
-- course deletion (null value violation when SET NULL fired). Make it nullable so
-- deleting a course preserves enrollment history for accounting/auditing instead
-- of cascading all enrollments away.
ALTER TABLE public.enrollments ALTER COLUMN course_id DROP NOT NULL;

ALTER TABLE public.enrollments DROP CONSTRAINT IF EXISTS enrollments_course_id_fkey;
ALTER TABLE public.enrollments ADD CONSTRAINT enrollments_course_id_fkey
  FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE SET NULL;

-- Defensive: make sure other SET NULL targets are nullable too
ALTER TABLE public.wallet_transactions ALTER COLUMN course_id DROP NOT NULL;
ALTER TABLE public.live_sessions ALTER COLUMN course_id DROP NOT NULL;
