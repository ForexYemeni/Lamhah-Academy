-- Safe curriculum outline RPC + preview lesson storage policy
CREATE OR REPLACE FUNCTION public.get_course_curriculum_outline(p_course_id uuid)
RETURNS TABLE(
  id uuid,
  section_id uuid,
  title text,
  description text,
  content_type text,
  duration_seconds int,
  sort_order int,
  is_preview boolean
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    l.id,
    l.section_id,
    l.title,
    l.description,
    l.content_type,
    l.duration_seconds,
    l.sort_order,
    l.is_preview
  FROM public.lessons l
  JOIN public.course_sections s ON s.id = l.section_id
  JOIN public.courses c ON c.id = s.course_id
  WHERE s.course_id = p_course_id
    AND (
      c.status = 'published'
      OR c.instructor_id = (SELECT auth.uid())
      OR private.is_admin()
    )
  ORDER BY s.sort_order, l.sort_order;
$$;

GRANT EXECUTE ON FUNCTION public.get_course_curriculum_outline(uuid) TO anon, authenticated;

DROP POLICY IF EXISTS lesson_content_read ON storage.objects;
CREATE POLICY lesson_content_read
  ON storage.objects
  FOR SELECT
  TO anon, authenticated
  USING (
    bucket_id = 'lesson-content'
    AND (
      (SELECT private.is_admin())
      OR EXISTS (
        SELECT 1
        FROM public.enrollments e
        WHERE e.student_id = (SELECT auth.uid())
          AND e.status IN ('active', 'completed')
          AND e.course_id::text = split_part(objects.name, '/', 1)
      )
      OR EXISTS (
        SELECT 1
        FROM public.courses c
        WHERE c.instructor_id = (SELECT auth.uid())
          AND c.id::text = split_part(objects.name, '/', 1)
      )
      OR EXISTS (
        SELECT 1
        FROM public.lessons l
        JOIN public.course_sections s ON s.id = l.section_id
        JOIN public.courses c ON c.id = s.course_id
        WHERE l.storage_path = objects.name
          AND l.is_preview = true
          AND c.status = 'published'
      )
    )
  );

NOTIFY pgrst, 'reload schema';
