-- =========================================================
-- Phase 6 Migration: Site content management columns
-- =========================================================

-- Add site content management columns to platform_settings if they don't exist
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='hero_title') THEN
    ALTER TABLE public.platform_settings ADD COLUMN hero_title text NOT NULL DEFAULT 'أكاديمية لمحة الطبية';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='hero_subtitle') THEN
    ALTER TABLE public.platform_settings ADD COLUMN hero_subtitle text NOT NULL DEFAULT 'المعرفة الطبية تبدأ من هنا — منصة تعليمية طبية يمنية متكاملة';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='hero_image_url') THEN
    ALTER TABLE public.platform_settings ADD COLUMN hero_image_url text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='hero_cta_text') THEN
    ALTER TABLE public.platform_settings ADD COLUMN hero_cta_text text NOT NULL DEFAULT 'ابدأ الآن';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='about_text') THEN
    ALTER TABLE public.platform_settings ADD COLUMN about_text text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='privacy_policy') THEN
    ALTER TABLE public.platform_settings ADD COLUMN privacy_policy text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='terms_of_service') THEN
    ALTER TABLE public.platform_settings ADD COLUMN terms_of_service text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='announcements') THEN
    ALTER TABLE public.platform_settings ADD COLUMN announcements jsonb NOT NULL DEFAULT '[]'::jsonb;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='home_banners') THEN
    ALTER TABLE public.platform_settings ADD COLUMN home_banners jsonb NOT NULL DEFAULT '[]'::jsonb;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='platform_settings' AND column_name='display_toggles') THEN
    ALTER TABLE public.platform_settings ADD COLUMN display_toggles jsonb NOT NULL DEFAULT '{"show_hero":true,"show_stats":true,"show_categories":true,"show_banners":true,"show_live":true,"show_library":true,"show_community":true}'::jsonb;
  END IF;
END $$;

-- Announcements table for targeted notifications
CREATE TABLE IF NOT EXISTS public.announcements (
  id bigserial PRIMARY KEY,
  title text NOT NULL,
  body text NOT NULL,
  audience text NOT NULL DEFAULT 'all', -- all / students / instructors / staff / admins
  is_active boolean NOT NULL DEFAULT true,
  is_published boolean NOT NULL DEFAULT true,
  priority integer NOT NULL DEFAULT 0,
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS announcements_read_all ON public.announcements;
CREATE POLICY announcements_read_all ON public.announcements
  FOR SELECT TO authenticated USING (
    is_published = true
    AND is_active = true
    AND (starts_at IS NULL OR starts_at <= now())
    AND (ends_at IS NULL OR ends_at >= now())
  );

DROP POLICY IF EXISTS announcements_admin_all ON public.announcements;
CREATE POLICY announcements_admin_all ON public.announcements
  FOR ALL TO authenticated USING ((SELECT private.is_admin()));

-- Community post categories
CREATE TABLE IF NOT EXISTS public.community_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  name_ar text NOT NULL,
  icon text NOT NULL DEFAULT 'forum',
  color text NOT NULL DEFAULT '#0D9488',
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.community_categories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS community_categories_read_all ON public.community_categories;
CREATE POLICY community_categories_read_all ON public.community_categories
  FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS community_categories_admin_all ON public.community_categories;
CREATE POLICY community_categories_admin_all ON public.community_categories
  FOR ALL TO authenticated USING ((SELECT private.is_admin()));

-- Add category_id to community posts if missing
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='community_posts' AND column_name='category_id') THEN
    ALTER TABLE public.community_posts ADD COLUMN category_id uuid REFERENCES public.community_categories(id) ON DELETE SET NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='community_posts' AND column_name='is_pinned') THEN
    ALTER TABLE public.community_posts ADD COLUMN is_pinned boolean NOT NULL DEFAULT false;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='community_posts' AND column_name='comments_closed') THEN
    ALTER TABLE public.community_posts ADD COLUMN comments_closed boolean NOT NULL DEFAULT false;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_posts_pinned_time ON public.community_posts(is_pinned DESC, created_at DESC);

-- Community reports
CREATE TABLE IF NOT EXISTS public.community_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id uuid REFERENCES public.community_posts(id) ON DELETE CASCADE,
  comment_id uuid REFERENCES public.community_comments(id) ON DELETE CASCADE,
  reporter_id uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
  reason text NOT NULL,
  status text NOT NULL DEFAULT 'pending', -- pending / reviewed / resolved / rejected
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_at timestamptz
);

ALTER TABLE public.community_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS community_reports_owner_insert ON public.community_reports;
CREATE POLICY community_reports_owner_insert ON public.community_reports
  FOR INSERT TO authenticated WITH CHECK (reporter_id = auth.uid());

DROP POLICY IF EXISTS community_reports_admin_all ON public.community_reports;
CREATE POLICY community_reports_admin_all ON public.community_reports
  FOR ALL TO authenticated USING ((SELECT private.is_admin()));

-- User blocks
CREATE TABLE IF NOT EXISTS public.user_blocks (
  blocker_id uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
  blocked_id uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id)
);

ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS user_blocks_self_all ON public.user_blocks;
CREATE POLICY user_blocks_self_all ON public.user_blocks
  FOR ALL TO authenticated USING (blocker_id = auth.uid()) WITH CHECK (blocker_id = auth.uid());

-- Live sessions additional columns
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='live_sessions' AND column_name='status') THEN
    ALTER TABLE public.live_sessions ADD COLUMN status text NOT NULL DEFAULT 'draft';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='live_sessions' AND column_name='stream_url') THEN
    ALTER TABLE public.live_sessions ADD COLUMN stream_url text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='live_sessions' AND column_name='external_link') THEN
    ALTER TABLE public.live_sessions ADD COLUMN external_link text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='live_sessions' AND column_name='max_participants') THEN
    ALTER TABLE public.live_sessions ADD COLUMN max_participants integer NOT NULL DEFAULT 0;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='live_sessions' AND column_name='registration_deadline') THEN
    ALTER TABLE public.live_sessions ADD COLUMN registration_deadline timestamptz;
  END IF;
END $$;

-- Live session registrations
CREATE TABLE IF NOT EXISTS public.live_session_registrations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id uuid NOT NULL REFERENCES public.live_sessions(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  registered_at timestamptz NOT NULL DEFAULT now(),
  attended boolean NOT NULL DEFAULT false,
  UNIQUE(session_id, user_id)
);

ALTER TABLE public.live_session_registrations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS live_reg_self_all ON public.live_session_registrations;
CREATE POLICY live_reg_self_all ON public.live_session_registrations
  FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS live_reg_admin_all ON public.live_session_registrations;
CREATE POLICY live_reg_admin_all ON public.live_session_registrations
  FOR ALL TO authenticated USING ((SELECT private.is_admin()));

CREATE INDEX IF NOT EXISTS idx_live_reg_session ON public.live_session_registrations(session_id);

-- Knowledge library: add is_paid flag and purchase tracking
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='library_items' AND column_name='is_paid') THEN
    ALTER TABLE public.library_items ADD COLUMN is_paid boolean NOT NULL DEFAULT false;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='library_items' AND column_name='price_usd') THEN
    ALTER TABLE public.library_items ADD COLUMN price_usd numeric NOT NULL DEFAULT 0;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='library_items' AND column_name='file_path') THEN
    ALTER TABLE public.library_items ADD COLUMN file_path text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='library_items' AND column_name='specialty') THEN
    ALTER TABLE public.library_items ADD COLUMN specialty text NOT NULL DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='library_items' AND column_name='deleted_at') THEN
    ALTER TABLE public.library_items ADD COLUMN deleted_at timestamptz;
  END IF;
END $$;

-- Library purchases
CREATE TABLE IF NOT EXISTS public.library_purchases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id uuid NOT NULL REFERENCES public.library_items(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount_usd numeric NOT NULL DEFAULT 0,
  purchased_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(item_id, user_id)
);

ALTER TABLE public.library_purchases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS library_purchase_self_all ON public.library_purchases;
CREATE POLICY library_purchase_self_all ON public.library_purchases
  FOR SELECT TO authenticated USING (user_id = auth.uid());

DROP POLICY IF EXISTS library_purchase_admin_all ON public.library_purchases;
CREATE POLICY library_purchase_admin_all ON public.library_purchases
  FOR ALL TO authenticated USING ((SELECT private.is_admin()));

-- Insert default community categories if empty
INSERT INTO public.community_categories (name, name_ar, icon, color, sort_order)
SELECT 'general', 'عام', 'forum', '#0D9488', 0
WHERE NOT EXISTS (SELECT 1 FROM public.community_categories LIMIT 1);
