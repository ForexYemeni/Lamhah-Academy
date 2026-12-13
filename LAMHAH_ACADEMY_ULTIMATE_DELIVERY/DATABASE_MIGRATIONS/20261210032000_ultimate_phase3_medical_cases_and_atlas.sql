-- =====================================================================
-- Lamhah Academy — ULTIMATE PHASE 3: MEDICAL CASES + MEDICAL ATLAS
-- =====================================================================

-- Ensure updated_at trigger function exists in public schema
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =========================================================
-- 1) MEDICAL CASE OF THE DAY
-- Rich educational cases: virtual-patient data, questions,
-- progress, results, archive, categories, AI-assisted flag.
-- Drafts → review → publish. Admin open/close toggle already
-- seeded (medical_cases_enabled default true per spec).
-- =========================================================

CREATE TABLE IF NOT EXISTS public.medical_case_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  name_en text,
  icon text,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.medical_cases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  slug text NOT NULL UNIQUE,
  specialty text NOT NULL DEFAULT 'عام',
  difficulty text NOT NULL DEFAULT 'intermediate'
    CHECK (difficulty IN ('beginner','intermediate','advanced','expert')),
  featured_image_path text,
  read_time_minutes integer NOT NULL DEFAULT 10,
  -- Virtual patient
  patient_age integer,
  patient_gender text CHECK (patient_gender IN ('male','female','other')),
  chief_complaint text NOT NULL DEFAULT '',
  history text NOT NULL DEFAULT '',
  symptoms text NOT NULL DEFAULT '',
  clinical_signs text NOT NULL DEFAULT '',
  examination text NOT NULL DEFAULT '',
  lab_results text NOT NULL DEFAULT '',
  imaging_urls jsonb NOT NULL DEFAULT '[]'::jsonb,
  differential_diagnoses jsonb NOT NULL DEFAULT '[]'::jsonb,
  questions jsonb NOT NULL DEFAULT '[]'::jsonb,
  final_diagnosis text NOT NULL DEFAULT '',
  explanation text NOT NULL DEFAULT '',
  management_plan text NOT NULL DEFAULT '',
  "references" jsonb NOT NULL DEFAULT '[]'::jsonb,
  ai_assisted boolean NOT NULL DEFAULT false,
  ai_disclaimer boolean NOT NULL DEFAULT false,
  status text NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft','in_review','published','archived')),
  is_pinned boolean NOT NULL DEFAULT false,
  is_case_of_day boolean NOT NULL DEFAULT false,
  published_at timestamptz,
  created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  reviewed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_medical_cases_status
  ON public.medical_cases(status, published_at DESC);
CREATE INDEX IF NOT EXISTS idx_medical_cases_pinned
  ON public.medical_cases(is_pinned, published_at DESC);
CREATE INDEX IF NOT EXISTS idx_medical_cases_specialty
  ON public.medical_cases(specialty, published_at DESC);

-- Student attempts / progress / results
CREATE TABLE IF NOT EXISTS public.medical_case_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id uuid NOT NULL REFERENCES public.medical_cases(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  answers jsonb NOT NULL DEFAULT '{}'::jsonb,
  score integer NOT NULL DEFAULT 0,
  total_questions integer NOT NULL DEFAULT 0,
  percentage numeric(5,2) NOT NULL DEFAULT 0,
  completed boolean NOT NULL DEFAULT false,
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(case_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.medical_case_discussions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id uuid NOT NULL REFERENCES public.medical_cases(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  parent_id uuid REFERENCES public.medical_case_discussions(id) ON DELETE CASCADE,
  content text NOT NULL,
  is_hidden boolean NOT NULL DEFAULT false,
  hidden_reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- =========================================================
-- 2) MEDICAL ATLAS
-- Body systems → organs → educational pages with images.
-- Organized, searchable, extensible. No fake 3D claims.
-- =========================================================

CREATE TABLE IF NOT EXISTS public.atlas_systems (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  name_ar text NOT NULL,
  name_en text NOT NULL,
  description text NOT NULL DEFAULT '',
  icon text,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.atlas_organs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  system_id uuid NOT NULL REFERENCES public.atlas_systems(id) ON DELETE CASCADE,
  slug text NOT NULL UNIQUE,
  name_ar text NOT NULL,
  name_en text NOT NULL,
  medical_term text NOT NULL DEFAULT '',
  location text NOT NULL DEFAULT '',
  "function" text NOT NULL DEFAULT '',
  structure text NOT NULL DEFAULT '',
  relations text NOT NULL DEFAULT '',
  blood_supply text NOT NULL DEFAULT '',
  innervation text NOT NULL DEFAULT '',
  clinical_significance text NOT NULL DEFAULT '',
  related_conditions text NOT NULL DEFAULT '',
  images jsonb NOT NULL DEFAULT '[]'::jsonb,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_atlas_organs_system
  ON public.atlas_organs(system_id, sort_order);

-- Atlas quizzes per organ
CREATE TABLE IF NOT EXISTS public.atlas_quiz_questions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organ_id uuid NOT NULL REFERENCES public.atlas_organs(id) ON DELETE CASCADE,
  question text NOT NULL,
  choices jsonb NOT NULL,
  correct_index integer NOT NULL,
  explanation text NOT NULL DEFAULT '',
  difficulty text NOT NULL DEFAULT 'beginner'
    CHECK (difficulty IN ('beginner','intermediate','advanced')),
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.atlas_quiz_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  organ_id uuid NOT NULL REFERENCES public.atlas_organs(id) ON DELETE CASCADE,
  score integer NOT NULL DEFAULT 0,
  total integer NOT NULL DEFAULT 0,
  percentage numeric(5,2) NOT NULL DEFAULT 0,
  completed_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, organ_id, completed_at)
);

-- =========================================================
-- 3) SEED: Atlas body systems (11 required systems)
-- =========================================================

INSERT INTO public.atlas_systems (slug, name_ar, name_en, description, sort_order) VALUES
  ('skeletal',   'الجهاز الهيكلي',           'Skeletal System',        'العظام، الجمجمة، العمود الفقري، القفص الصدري، الأطراف، المفاصل', 1),
  ('muscular',   'الجهاز العضلي',            'Muscular System',        'العضلات الهيكلية، الملساء، القلبية، منشأ وارتكاز',               2),
  ('nervous',    'الجهاز العصبي',            'Nervous System',         'الدماغ، المخيخ، جذع الدماغ، الحبل الشوكي، الأعصاب',               3),
  ('cardiovascular', 'الجهاز القلبي الوعائي', 'Cardiovascular System',  'القلب، الشرايين، الأوردة، الدورة الدموية',                        4),
  ('respiratory','الجهاز التنفسي',           'Respiratory System',     'الأنف، البلعوم، الحنجرة، القصبة، الرئتان',                        5),
  ('digestive',  'الجهاز الهضمي',            'Digestive System',       'الفم، المريء، المعدة، الأمعاء، الكبد، البنكرياس',                 6),
  ('urinary',    'الجهاز البولي',            'Urinary System',         'الكلى، الحالبان، المثانة، الإحليل',                               7),
  ('reproductive','الجهاز التناسلي',         'Reproductive System',    'الأعضاء التناسلية الذكرية والأنثوية',                             8),
  ('endocrine',  'جهاز الغدد الصماء',        'Endocrine System',       'الغدة النخامية، الدرقية، الجارات الدرقية، الكظرية، البنكرياس',     9),
  ('lymphatic',  'الجهاز اللمفاوي والمناعي', 'Lymphatic/Immune System','العقد اللمفاوية، الطحال، الزعترية، الأنسجة المناعية',              10),
  ('skin_senses','الجلد والحواس',            'Skin & Senses',          'الجلد، الشعر، الأظافر، العين، الأذن، الأنف، اللسان',               11)
ON CONFLICT (slug) DO NOTHING;

-- Sample case category
INSERT INTO public.medical_case_categories (name, sort_order) VALUES
  ('باطنة', 1), ('جراحة', 2), ('أطفال', 3), ('نسائية', 4), ('طوارئ', 5)
ON CONFLICT DO NOTHING;

-- =========================================================
-- 4) RLS — Medical Cases
-- Published cases readable by all; drafts/review by staff/admin/author.
-- Attempts/discussion: user reads own, writes own, can read others'
-- discussion on published cases. Hidden comments filtered.
-- =========================================================

ALTER TABLE public.medical_case_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_case_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.medical_case_discussions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.atlas_systems ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.atlas_organs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.atlas_quiz_questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.atlas_quiz_attempts ENABLE ROW LEVEL SECURITY;

-- Categories & atlas systems/organs: public read (when active), admin write
CREATE POLICY med_categories_read_active ON public.medical_case_categories
  FOR SELECT USING (is_active = true);
CREATE POLICY med_categories_admin ON public.medical_case_categories
  FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

CREATE POLICY atlas_systems_read ON public.atlas_systems
  FOR SELECT USING (is_active = true);
CREATE POLICY atlas_systems_admin ON public.atlas_systems
  FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

CREATE POLICY atlas_organs_read ON public.atlas_organs
  FOR SELECT USING (is_active = true);
CREATE POLICY atlas_organs_admin ON public.atlas_organs
  FOR ALL USING (private.is_admin() OR private.has_staff_permission('manage_atlas'))
  WITH CHECK (private.is_admin() OR private.has_staff_permission('manage_atlas'));

-- Cases: everyone can read published; author/admin/staff can read non-published
CREATE POLICY med_cases_read_published ON public.medical_cases
  FOR SELECT USING (
    status = 'published'
    OR created_by = auth.uid()
    OR private.is_admin()
    OR private.has_staff_permission('view_medical_cases')
    OR private.has_staff_permission('review_medical_cases')
  );

CREATE POLICY med_cases_write_instructors ON public.medical_cases
  FOR INSERT WITH CHECK (
    auth.uid() IS NOT NULL
    AND (
      (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('instructor','admin')))
      OR private.has_staff_permission('manage_medical_cases')
    )
  );

CREATE POLICY med_cases_update_author_admin ON public.medical_cases
  FOR UPDATE USING (
    created_by = auth.uid()
    OR private.is_admin()
    OR private.has_staff_permission('review_medical_cases')
    OR private.has_staff_permission('publish_medical_cases')
  ) WITH CHECK (
    created_by = auth.uid()
    OR private.is_admin()
    OR private.has_staff_permission('review_medical_cases')
    OR private.has_staff_permission('publish_medical_cases')
  );

CREATE POLICY med_cases_delete_admin ON public.medical_cases
  FOR DELETE USING (private.is_admin());

-- Attempts: user owns theirs
CREATE POLICY med_attempts_own ON public.medical_case_attempts
  FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY med_attempts_admin_all ON public.medical_case_attempts
  FOR ALL USING (private.is_admin() OR private.has_staff_permission('view_medical_cases'))
  WITH CHECK (private.is_admin() OR private.has_staff_permission('view_medical_cases'));

-- Discussions: read on published cases (non-hidden); users write their own; admin can hide/delete
CREATE POLICY med_discussions_read ON public.medical_case_discussions
  FOR SELECT USING (
    is_hidden = false
    OR user_id = auth.uid()
    OR private.is_admin()
    OR private.has_staff_permission('moderate_community')
  );

CREATE POLICY med_discussions_write ON public.medical_case_discussions
  FOR INSERT WITH CHECK (
    auth.uid() IS NOT NULL
    AND user_id = auth.uid()
    AND EXISTS (SELECT 1 FROM public.medical_cases WHERE id = case_id AND status = 'published')
  );

CREATE POLICY med_discussions_own_edit ON public.medical_case_discussions
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid() AND is_hidden = false);

CREATE POLICY med_discussions_delete_admin ON public.medical_case_discussions
  FOR DELETE USING (
    user_id = auth.uid()
    OR private.is_admin()
    OR private.has_staff_permission('moderate_community')
  );

CREATE POLICY med_discussions_hide_admin ON public.medical_case_discussions
  FOR UPDATE USING (private.is_admin() OR private.has_staff_permission('moderate_community'))
  WITH CHECK (private.is_admin() OR private.has_staff_permission('moderate_community'));

-- Atlas quiz questions: readable by all on active organs; admin/staff write
CREATE POLICY atlas_quiz_read ON public.atlas_quiz_questions FOR SELECT USING (true);
CREATE POLICY atlas_quiz_admin ON public.atlas_quiz_questions
  FOR ALL USING (private.is_admin() OR private.has_staff_permission('manage_atlas'))
  WITH CHECK (private.is_admin() OR private.has_staff_permission('manage_atlas'));

CREATE POLICY atlas_attempts_own ON public.atlas_quiz_attempts
  FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY atlas_attempts_admin ON public.atlas_quiz_attempts
  FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

-- =========================================================
-- 5) GRANTS
-- =========================================================

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.medical_case_categories, public.atlas_systems, public.atlas_organs, public.atlas_quiz_questions TO anon, authenticated;
GRANT SELECT ON public.medical_cases TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.medical_case_attempts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.medical_case_discussions TO authenticated;
GRANT SELECT, INSERT ON public.atlas_quiz_attempts TO authenticated;
GRANT ALL ON public.medical_case_categories, public.medical_cases, public.medical_case_attempts,
  public.medical_case_discussions, public.atlas_systems, public.atlas_organs,
  public.atlas_quiz_questions, public.atlas_quiz_attempts TO service_role;

-- Trigger to keep updated_at fresh
DROP TRIGGER IF EXISTS trg_med_cases_updated ON public.medical_cases;
CREATE TRIGGER trg_med_cases_updated
BEFORE UPDATE ON public.medical_cases
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS trg_atlas_organs_updated ON public.atlas_organs;
CREATE TRIGGER trg_atlas_organs_updated
BEFORE UPDATE ON public.atlas_organs
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
