-- Allow course deletion when there are referenced payment orders or enrollments
-- by setting their course_id to NULL (preserves payment history for accounting).
ALTER TABLE public.payment_orders
  DROP CONSTRAINT IF EXISTS payment_orders_course_id_fkey;
ALTER TABLE public.payment_orders
  ADD CONSTRAINT payment_orders_course_id_fkey
    FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE SET NULL;

-- Safely apply same to enrollments if the constraint exists
DO $$
BEGIN
  BEGIN
    ALTER TABLE public.enrollments DROP CONSTRAINT IF EXISTS enrollments_course_id_fkey;
    ALTER TABLE public.enrollments ADD CONSTRAINT enrollments_course_id_fkey
      FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE SET NULL;
  EXCEPTION WHEN undefined_object THEN NULL;
  END;
END $$;
