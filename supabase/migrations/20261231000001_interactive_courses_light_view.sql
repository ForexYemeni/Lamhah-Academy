-- Interactive-courses hub light view.
--
-- Applied to production directly on 2026-12-31 as part of the
-- "بلمح البصر" performance overhaul; this file is the canonical
-- migration record so fresh environments get the same object.
--
-- Why: the courses hub previously did `interactive_courses.select('*')`
-- which pulled every course's full modules_json / cases_json / exam_json /
-- flashcards_json payloads (~483 KB for 30 rows). The hub only needs the
-- list columns plus computed counts, so it now selects from this view
-- (~15 KB) and a course's full row is fetched on demand when opened.

CREATE OR REPLACE VIEW public.interactive_courses_light AS
SELECT
  ic.id,
  ic.slug,
  ic.built_in_key,
  ic.title,
  ic.subtitle,
  ic.category,
  ic.cover_asset,
  ic.is_paid,
  ic.price_usd,
  ic.price_yer,
  ic.original_price_yer,
  ic.discount_label,
  ic.is_most_popular,
  ic.pass_percentage,
  ic.retake_fee_yer,
  ic.exam_duration_minutes,
  ic.sort_order,
  ic.is_published,
  ic.category_id,
  ic.created_at,
  CASE
    WHEN jsonb_typeof(ic.modules_json) = 'array' THEN jsonb_array_length(ic.modules_json)
    ELSE 0
  END AS modules_count,
  CASE
    WHEN jsonb_typeof(ic.cases_json) = 'array' THEN jsonb_array_length(ic.cases_json)
    ELSE 0
  END AS cases_count,
  CASE
    WHEN jsonb_typeof(ic.exam_json) = 'array' THEN jsonb_array_length(ic.exam_json)
    ELSE 0
  END AS exam_count,
  CASE
    WHEN jsonb_typeof(ic.flashcards_json) = 'array' THEN jsonb_array_length(ic.flashcards_json)
    ELSE 0
  END AS flashcards_count,
  cat.name AS category_name
FROM interactive_courses ic
LEFT JOIN categories cat ON cat.id = ic.category_id;

-- Views resolve underlying-table privileges via the view owner unless the
-- view is declared SECURITY_INVOKER; keep parity with prod (security_invoker
-- is on) so RLS of interactive_courses applies to every reader.
ALTER VIEW public.interactive_courses_light SET (security_invoker = true);

GRANT SELECT ON public.interactive_courses_light TO authenticated;
