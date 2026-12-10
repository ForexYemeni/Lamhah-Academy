-- Convert courses.is_free from GENERATED ALWAYS to a trigger-synchronized regular column
-- so existing mobile APK builds work immediately without needing to reinstall.

ALTER TABLE public.courses
  ALTER COLUMN is_free DROP EXPRESSION;

ALTER TABLE public.courses
  ALTER COLUMN is_free SET DEFAULT true;

UPDATE public.courses
SET is_free = (price = 0);

ALTER TABLE public.courses
  ALTER COLUMN is_free SET NOT NULL;

CREATE OR REPLACE FUNCTION private.guard_course_publication()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT private.is_admin() THEN
    IF new.status IN ('published', 'rejected', 'archived') THEN
      RAISE EXCEPTION 'Only academy administrators can publish, reject, or archive courses';
    END IF;
    IF tg_op = 'UPDATE' AND old.status = 'published' AND new.status <> 'published' THEN
      RAISE EXCEPTION 'Only academy administrators can change a published course status';
    END IF;
  END IF;

  new.is_free := (coalesce(new.price, 0) = 0);
  new.updated_at := now();
  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS guard_course_publication ON public.courses;
CREATE TRIGGER guard_course_publication
  BEFORE INSERT OR UPDATE ON public.courses
  FOR EACH ROW
  EXECUTE FUNCTION private.guard_course_publication();

NOTIFY pgrst, 'reload schema';
