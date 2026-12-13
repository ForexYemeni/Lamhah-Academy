-- =====================================================================
-- LAMHAH ACADEMY — ULTIMATE EXPANSION | PHASE 2
-- Community (مجتمع لمحة) + Live Sessions (الجلسات المباشرة)
-- + Knowledge Library (مكتبة المعرفة)
-- ADDITIVE ONLY. All new systems default OFF via system_toggles.
-- =====================================================================

-- ============================================================
-- 1. COMMUNITY
-- ============================================================

CREATE TABLE IF NOT EXISTS public.community_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  description text NOT NULL DEFAULT '',
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.community_categories (name, description, sort_order) VALUES
  ('نقاشات عامة', 'نقاشات تعليمية واجتماعية عامة', 1),
  ('أسئلة واستفسارات', 'اطرح أسئلتك واحصل على إجابات من المجتمع', 2),
  ('مشاركات تعليمية', 'ملخصات وروابط ومصادر مفيدة', 3),
  ('قصص نجاح', 'تجارب ملهمة من طلاب الأكاديمية', 4),
  ('اقتراحات وتطوير', 'اقتراحاتك لتطوير الأكاديمية', 5)
ON CONFLICT (name) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.community_posts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  author_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category_id uuid REFERENCES public.community_categories(id) ON DELETE SET NULL,
  title text NOT NULL DEFAULT '',
  body text NOT NULL,
  image_path text,
  is_pinned boolean NOT NULL DEFAULT false,
  is_hidden boolean NOT NULL DEFAULT false,
  likes_count integer NOT NULL DEFAULT 0,
  comments_count integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.community_comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id uuid NOT NULL REFERENCES public.community_posts(id) ON DELETE CASCADE,
  author_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  body text NOT NULL,
  is_hidden boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.community_likes (
  post_id uuid NOT NULL REFERENCES public.community_posts(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (post_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.community_reposts (
  post_id uuid NOT NULL REFERENCES public.community_posts(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (post_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.user_blocks (
  blocker_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  blocked_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id <> blocked_id)
);

CREATE TABLE IF NOT EXISTS public.community_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  target_type text NOT NULL CHECK (target_type IN ('post','comment')),
  target_id uuid NOT NULL,
  reason text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','reviewed','actioned','dismissed')),
  reviewed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.community_memberships (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  can_post boolean NOT NULL DEFAULT true,
  suspended boolean NOT NULL DEFAULT false,
  warnings_count integer NOT NULL DEFAULT 0,
  joined_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.community_moderation_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  action text NOT NULL,
  target_type text NOT NULL DEFAULT '',
  target_id uuid,
  reason text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Community RLS
ALTER TABLE public.community_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_reposts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.community_moderation_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS community_categories_read ON public.community_categories;
CREATE POLICY community_categories_read ON public.community_categories
  FOR SELECT TO authenticated USING (is_active OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_categories_admin ON public.community_categories;
CREATE POLICY community_categories_admin ON public.community_categories
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

-- Posts: visible only when community is enabled, not hidden, and author is
-- not blocked by the viewer (enforced at DB level, not just UI).
DROP POLICY IF EXISTS community_posts_read ON public.community_posts;
CREATE POLICY community_posts_read ON public.community_posts
  FOR SELECT TO authenticated
  USING (
    (SELECT private.is_admin())
    OR (
      EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'community_enabled' AND is_enabled = true)
      AND is_hidden = false
      AND NOT EXISTS (
        SELECT 1 FROM public.user_blocks ub
        WHERE ub.blocker_id = (SELECT auth.uid()) AND ub.blocked_id = community_posts.author_id
      )
    )
  );

DROP POLICY IF EXISTS community_posts_insert ON public.community_posts;
CREATE POLICY community_posts_insert ON public.community_posts
  FOR INSERT TO authenticated
  WITH CHECK (
    author_id = (SELECT auth.uid())
    AND EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'community_enabled' AND is_enabled = true)
    AND NOT EXISTS (
      SELECT 1 FROM public.community_memberships cm
      WHERE cm.user_id = (SELECT auth.uid()) AND (cm.suspended = true OR cm.can_post = false)
    )
  );

DROP POLICY IF EXISTS community_posts_update ON public.community_posts;
CREATE POLICY community_posts_update ON public.community_posts
  FOR UPDATE TO authenticated
  USING (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
  WITH CHECK (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_posts_delete ON public.community_posts;
CREATE POLICY community_posts_delete ON public.community_posts
  FOR DELETE TO authenticated
  USING (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_comments_read ON public.community_comments;
CREATE POLICY community_comments_read ON public.community_comments
  FOR SELECT TO authenticated
  USING (
    (SELECT private.is_admin())
    OR (
      EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'community_enabled' AND is_enabled = true)
      AND is_hidden = false
      AND NOT EXISTS (
        SELECT 1 FROM public.user_blocks ub
        WHERE ub.blocker_id = (SELECT auth.uid()) AND ub.blocked_id = community_comments.author_id
      )
    )
  );

DROP POLICY IF EXISTS community_comments_insert ON public.community_comments;
CREATE POLICY community_comments_insert ON public.community_comments
  FOR INSERT TO authenticated
  WITH CHECK (
    author_id = (SELECT auth.uid())
    AND EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'community_enabled' AND is_enabled = true)
    AND NOT EXISTS (
      SELECT 1 FROM public.community_memberships cm
      WHERE cm.user_id = (SELECT auth.uid()) AND (cm.suspended = true OR cm.can_post = false)
    )
  );

DROP POLICY IF EXISTS community_comments_update ON public.community_comments;
CREATE POLICY community_comments_update ON public.community_comments
  FOR UPDATE TO authenticated
  USING (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
  WITH CHECK (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_comments_delete ON public.community_comments;
CREATE POLICY community_comments_delete ON public.community_comments
  FOR DELETE TO authenticated
  USING (author_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_likes_all ON public.community_likes;
CREATE POLICY community_likes_all ON public.community_likes
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS community_reposts_all ON public.community_reposts;
CREATE POLICY community_reposts_all ON public.community_reposts
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS user_blocks_owner ON public.user_blocks;
CREATE POLICY user_blocks_owner ON public.user_blocks
  FOR ALL TO authenticated
  USING (blocker_id = (SELECT auth.uid()))
  WITH CHECK (blocker_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS community_reports_insert ON public.community_reports;
CREATE POLICY community_reports_insert ON public.community_reports
  FOR INSERT TO authenticated
  WITH CHECK (reporter_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS community_reports_admin ON public.community_reports;
CREATE POLICY community_reports_admin ON public.community_reports
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS community_memberships_read ON public.community_memberships;
CREATE POLICY community_memberships_read ON public.community_memberships
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS community_memberships_admin ON public.community_memberships;
CREATE POLICY community_memberships_admin ON public.community_memberships
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS community_modlog_admin ON public.community_moderation_log;
CREATE POLICY community_modlog_admin ON public.community_moderation_log
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

GRANT SELECT ON public.community_categories TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.community_categories TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.community_posts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.community_comments TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.community_likes TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.community_reposts TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.user_blocks TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.community_reports TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.community_memberships TO authenticated;
GRANT SELECT, INSERT ON public.community_moderation_log TO authenticated;

-- Auto-create membership row on first post attempt is handled by app via upsert;
-- counters trigger:
CREATE OR REPLACE FUNCTION private.sync_community_counters()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF tg_op = 'INSERT' THEN
    UPDATE public.community_posts SET comments_count = comments_count + 1 WHERE id = new.post_id;
    RETURN new;
  ELSIF tg_op = 'DELETE' THEN
    UPDATE public.community_posts SET comments_count = GREATEST(comments_count - 1, 0) WHERE id = old.post_id;
    RETURN old;
  END IF;
  RETURN NULL;
END;
$function$;

DROP TRIGGER IF EXISTS trg_sync_community_counters ON public.community_comments;
CREATE TRIGGER trg_sync_community_counters
  AFTER INSERT OR DELETE ON public.community_comments
  FOR EACH ROW EXECUTE FUNCTION private.sync_community_counters();

CREATE OR REPLACE FUNCTION private.sync_community_likes()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF tg_op = 'INSERT' THEN
    UPDATE public.community_posts SET likes_count = likes_count + 1 WHERE id = new.post_id;
    RETURN new;
  ELSIF tg_op = 'DELETE' THEN
    UPDATE public.community_posts SET likes_count = GREATEST(likes_count - 1, 0) WHERE id = old.post_id;
    RETURN old;
  END IF;
  RETURN NULL;
END;
$function$;

DROP TRIGGER IF EXISTS trg_sync_community_likes ON public.community_likes;
CREATE TRIGGER trg_sync_community_likes
  AFTER INSERT OR DELETE ON public.community_likes
  FOR EACH ROW EXECUTE FUNCTION private.sync_community_likes();

-- ============================================================
-- 2. LIVE SESSIONS
-- ============================================================

CREATE TABLE IF NOT EXISTS public.live_permissions (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  can_create boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.live_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  instructor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  course_id uuid REFERENCES public.courses(id) ON DELETE SET NULL,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  starts_at timestamptz NOT NULL,
  duration_minutes integer NOT NULL DEFAULT 60,
  seats integer NOT NULL DEFAULT 100,
  audience_type text NOT NULL DEFAULT 'all' CHECK (audience_type IN ('all','enrolled')),
  is_paid boolean NOT NULL DEFAULT false,
  price numeric(14,2) NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled','live','completed','cancelled')),
  approval_status text NOT NULL DEFAULT 'pending' CHECK (approval_status IN ('pending','approved','rejected')),
  join_url text NOT NULL DEFAULT '',
  provider text NOT NULL DEFAULT '',
  recording_url text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.live_registrations (
  session_id uuid NOT NULL REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'registered' CHECK (status IN ('registered','cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (session_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.live_attendance (
  session_id uuid NOT NULL REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  joined_at timestamptz NOT NULL DEFAULT now(),
  left_at timestamptz,
  PRIMARY KEY (session_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.live_ratings (
  session_id uuid NOT NULL REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  student_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  rating integer NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (session_id, student_id)
);

-- Live provider settings (additive columns on platform_settings)
ALTER TABLE public.platform_settings
  ADD COLUMN IF NOT EXISTS live_provider text NOT NULL DEFAULT 'jitsi',
  ADD COLUMN IF NOT EXISTS live_join_url_template text NOT NULL DEFAULT '';

ALTER TABLE public.live_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_registrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_ratings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS live_permissions_read ON public.live_permissions;
CREATE POLICY live_permissions_read ON public.live_permissions
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS live_permissions_admin ON public.live_permissions;
CREATE POLICY live_permissions_admin ON public.live_permissions
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS live_sessions_read ON public.live_sessions;
CREATE POLICY live_sessions_read ON public.live_sessions
  FOR SELECT TO authenticated
  USING (
    (SELECT private.is_admin())
    OR instructor_id = (SELECT auth.uid())
    OR (
      approval_status = 'approved'
      AND EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'live_enabled' AND is_enabled = true)
    )
  );

DROP POLICY IF EXISTS live_sessions_insert ON public.live_sessions;
CREATE POLICY live_sessions_insert ON public.live_sessions
  FOR INSERT TO authenticated
  WITH CHECK (
    instructor_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.live_permissions lp
      WHERE lp.user_id = (SELECT auth.uid()) AND lp.can_create = true
    )
  );

DROP POLICY IF EXISTS live_sessions_update ON public.live_sessions;
CREATE POLICY live_sessions_update ON public.live_sessions
  FOR UPDATE TO authenticated
  USING (instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
  WITH CHECK (instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS live_sessions_delete ON public.live_sessions;
CREATE POLICY live_sessions_delete ON public.live_sessions
  FOR DELETE TO authenticated
  USING (instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS live_registrations_all ON public.live_registrations;
CREATE POLICY live_registrations_all ON public.live_registrations
  FOR ALL TO authenticated
  USING (student_id = (SELECT auth.uid()))
  WITH CHECK (student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS live_registrations_session_read ON public.live_registrations;
CREATE POLICY live_registrations_session_read ON public.live_registrations
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.live_sessions ls
      WHERE ls.id = live_registrations.session_id
        AND (ls.instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
    )
  );

DROP POLICY IF EXISTS live_attendance_insert ON public.live_attendance;
CREATE POLICY live_attendance_insert ON public.live_attendance
  FOR INSERT TO authenticated
  WITH CHECK (student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS live_attendance_read ON public.live_attendance;
CREATE POLICY live_attendance_read ON public.live_attendance
  FOR SELECT TO authenticated
  USING (
    student_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.live_sessions ls
      WHERE ls.id = live_attendance.session_id
        AND (ls.instructor_id = (SELECT auth.uid()) OR (SELECT private.is_admin()))
    )
  );

DROP POLICY IF EXISTS live_ratings_all ON public.live_ratings;
CREATE POLICY live_ratings_all ON public.live_ratings
  FOR ALL TO authenticated
  USING (student_id = (SELECT auth.uid()))
  WITH CHECK (student_id = (SELECT auth.uid()));

GRANT SELECT ON public.live_permissions TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.live_permissions TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.live_sessions TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.live_registrations TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.live_attendance TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.live_ratings TO authenticated;

-- ============================================================
-- 3. KNOWLEDGE LIBRARY
-- ============================================================

CREATE TABLE IF NOT EXISTS public.library_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.library_categories (name, sort_order) VALUES
  ('كتب إلكترونية', 1),
  ('مراجع طبية', 2),
  ('أدلة تدريبية', 3),
  ('ملخصات', 4),
  ('نماذج ووثائق', 5)
ON CONFLICT (name) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.library_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  author text NOT NULL DEFAULT '',
  publisher text NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  category_id uuid REFERENCES public.library_categories(id) ON DELETE SET NULL,
  item_type text NOT NULL DEFAULT 'book' CHECK (item_type IN ('book','pdf','medical_reference','guide','summary','document')),
  cover_path text,
  file_path text,
  is_free boolean NOT NULL DEFAULT true,
  price numeric(14,2) NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'USD',
  access_type text NOT NULL DEFAULT 'free' CHECK (access_type IN ('free','paid','plan','restricted')),
  allowed_roles text[] NOT NULL DEFAULT '{}',
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published')),
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.library_purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL REFERENCES public.library_items(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(14,2) NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'USD',
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','paid','rejected')),
  payment_reference text NOT NULL DEFAULT '',
  receipt_path text,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.library_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.library_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.library_purchases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS library_categories_read ON public.library_categories;
CREATE POLICY library_categories_read ON public.library_categories
  FOR SELECT TO authenticated USING (is_active OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS library_categories_admin ON public.library_categories;
CREATE POLICY library_categories_admin ON public.library_categories
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS library_items_read ON public.library_items;
CREATE POLICY library_items_read ON public.library_items
  FOR SELECT TO authenticated
  USING (
    (SELECT private.is_admin())
    OR created_by = (SELECT auth.uid())
    OR (
      status = 'published'
      AND EXISTS (SELECT 1 FROM public.system_toggles WHERE key = 'library_enabled' AND is_enabled = true)
    )
  );

DROP POLICY IF EXISTS library_items_admin ON public.library_items;
CREATE POLICY library_items_admin ON public.library_items
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS library_purchases_insert ON public.library_purchases;
CREATE POLICY library_purchases_insert ON public.library_purchases
  FOR INSERT TO authenticated
  WITH CHECK (
    user_id = (SELECT auth.uid())
    AND amount = (SELECT price FROM public.library_items WHERE id = library_purchases.item_id)
  );

DROP POLICY IF EXISTS library_purchases_read ON public.library_purchases;
CREATE POLICY library_purchases_read ON public.library_purchases
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS library_purchases_admin ON public.library_purchases;
CREATE POLICY library_purchases_admin ON public.library_purchases
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

GRANT SELECT ON public.library_categories TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.library_categories TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.library_items TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.library_purchases TO authenticated;

-- Private storage bucket for paid library files (signed URLs only)
INSERT INTO storage.buckets (id, name, public)
VALUES ('library-files', 'library-files', false)
ON CONFLICT (id) DO NOTHING;

-- Storage policies: uploads restricted to admins; reads only via signed URLs
-- generated by the library-access Edge Function (service role).
DROP POLICY IF EXISTS library_files_admin_upload ON storage.objects;
CREATE POLICY library_files_admin_upload ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'library-files' AND (SELECT private.is_admin()));

DROP POLICY IF EXISTS library_files_admin_update ON storage.objects;
CREATE POLICY library_files_admin_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (bucket_id = 'library-files' AND (SELECT private.is_admin()));

DROP POLICY IF EXISTS library_files_admin_delete ON storage.objects;
CREATE POLICY library_files_admin_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (bucket_id = 'library-files' AND (SELECT private.is_admin()));
