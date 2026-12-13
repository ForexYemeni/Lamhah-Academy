-- =====================================================================
-- LAMHAH ACADEMY — ULTIMATE EXPANSION | PHASE 1
-- Super Admin Control Center (system toggles, general settings, audit)
-- + Staff & Supervisors RBAC System
-- ADDITIVE ONLY: no existing table, policy, or function is removed/renamed.
-- Order: tables -> helper functions -> RLS policies -> grants.
-- =====================================================================

-- 1. System Toggles (admin-controlled feature switches, all OFF by default
--    except the medical cases section which is controllable and ON)
CREATE TABLE IF NOT EXISTS public.system_toggles (
  key text PRIMARY KEY,
  name_ar text NOT NULL,
  description text NOT NULL DEFAULT '',
  is_enabled boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.system_toggles (key, name_ar, description, is_enabled) VALUES
  ('community_enabled', 'مجتمع لمحة', 'المجتمع التعليمي والاجتماعي: المنشورات والتعليقات والتفاعلات', false),
  ('live_enabled', 'الجلسات المباشرة', 'نظام الجلسات المباشرة للمدربين والطلاب', false),
  ('library_enabled', 'مكتبة المعرفة', 'مكتبة الكتب والمراجع والملفات التعليمية', false),
  ('medical_cases_enabled', 'الحالات الطبية اليومية', 'قسم حالة لمحة الطبية اليومية التعليمية', true),
  ('atlas_enabled', 'أطلس لمحة الطبي', 'الأطلس التشريحي الطبي التفاعلي', false),
  ('ai_enabled', 'الذكاء الاصطناعي', 'مساعد لمحة الذكي التعليمي (يتطلب مفتاح API واختبار اتصال ناجح)', false),
  ('ai_subscriptions_enabled', 'اشتراكات الذكاء الاصطناعي', 'باقات الاشتراك الشهرية للذكاء الاصطناعي', false),
  ('staff_system_enabled', 'نظام المشرفين والموظفين', 'إدارة الموظفين والصلاحيات والرواتب', true),
  ('salaries_enabled', 'نظام الرواتب والمستحقات', 'تسجيل الرواتب والمكافآت والمدفوعات', false)
ON CONFLICT (key) DO NOTHING;

-- 2. General Academy Settings (additive columns on platform_settings)
ALTER TABLE public.platform_settings
  ADD COLUMN IF NOT EXISTS academy_name text NOT NULL DEFAULT 'أكاديمية لمحة',
  ADD COLUMN IF NOT EXISTS academy_tagline text NOT NULL DEFAULT 'تعلّم اليوم… واصنع مستقبلك',
  ADD COLUMN IF NOT EXISTS contact_email text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS contact_phone text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS support_whatsapp text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS logo_url text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS about_text text NOT NULL DEFAULT '';

-- 3. Staff Roles (RBAC permission templates)
CREATE TABLE IF NOT EXISTS public.staff_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  description text NOT NULL DEFAULT '',
  permissions jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.staff_roles (name, description, permissions) VALUES
  ('مشرف المجتمع', 'إشراف على منشورات وتعليقات وبلاغات مجتمع لمحة', '{"view_community": true, "moderate_community": true, "delete_posts": true, "hide_comments": true, "review_reports": true, "warn_users": true, "restrict_posting": true, "view_reports": true}'::jsonb),
  ('مشرف المحتوى', 'مراجعة محتوى الدورات والدروس قبل النشر', '{"view_courses": true, "review_courses": true, "approve_courses": true, "view_lessons": true}'::jsonb),
  ('مشرف الدورات', 'إدارة الدورات والأقسام والدروس', '{"view_courses": true, "manage_courses": true, "view_lessons": true, "manage_lessons": true}'::jsonb),
  ('مشرف مكتبة المعرفة', 'إدارة كتب وملفات مكتبة المعرفة', '{"view_library": true, "manage_library": true, "view_library_sales": true}'::jsonb),
  ('مشرف الجلسات المباشرة', 'مراجعة واعتماد الجلسات المباشرة', '{"view_live": true, "approve_live": true, "cancel_live": true, "view_attendance": true}'::jsonb),
  ('مشرف الحالات الطبية', 'مراجعة ونشر الحالات الطبية اليومية', '{"view_medical_cases": true, "review_medical_cases": true, "publish_medical_cases": true, "manage_medical_cases": true}'::jsonb),
  ('مشرف الأطلس الطبي', 'إدارة محتوى الأطلس التشريحي', '{"view_atlas": true, "manage_atlas": true}'::jsonb),
  ('مشرف الدعم الفني', 'دعم الطلاب والمدربين وحل المشكلات', '{"view_users": true, "view_courses": true, "view_payments": true, "view_reports": true}'::jsonb),
  ('مشرف الطلاب', 'متابعة الطلاب وتقدمهم', '{"view_users": true, "view_enrollments": true, "view_progress": true}'::jsonb),
  ('مشرف المدربين', 'متابعة المدربين وطلباتهم', '{"view_instructors": true, "view_applications": true, "view_instructor_courses": true}'::jsonb),
  ('مشرف المدفوعات', 'مراجعة المدفوعات بصلاحيات محدودة', '{"view_payments": true, "review_payments": true, "view_payouts": true}'::jsonb),
  ('مشرف عام', 'صلاحيات إشراف واسعة يحددها المالك', '{"view_community": true, "moderate_community": true, "view_courses": true, "review_courses": true, "view_library": true, "view_live": true, "view_medical_cases": true, "view_atlas": true, "view_users": true, "view_payments": true, "view_reports": true, "view_staff": true}'::jsonb)
ON CONFLICT (name) DO NOTHING;

-- 4. Staff Members
CREATE TABLE IF NOT EXISTS public.staff_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE REFERENCES public.profiles(id) ON DELETE CASCADE,
  role_id uuid REFERENCES public.staff_roles(id) ON DELETE SET NULL,
  job_title text NOT NULL DEFAULT '',
  hire_date date,
  contract_type text NOT NULL DEFAULT 'شهري',
  monthly_salary numeric(14,2) NOT NULL DEFAULT 0,
  bonus numeric(14,2) NOT NULL DEFAULT 0,
  commission_rate numeric(5,2) NOT NULL DEFAULT 0,
  payment_status text NOT NULL DEFAULT 'pending' CHECK (payment_status IN ('pending','paid','partial')),
  notes text NOT NULL DEFAULT '',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 5. Staff Payments (salaries, bonuses, commissions — accounting records only)
CREATE TABLE IF NOT EXISTS public.staff_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  staff_id uuid NOT NULL REFERENCES public.staff_members(id) ON DELETE CASCADE,
  amount numeric(14,2) NOT NULL DEFAULT 0,
  payment_type text NOT NULL DEFAULT 'salary' CHECK (payment_type IN ('salary','bonus','commission','allowance')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','paid','cancelled')),
  due_date date,
  paid_at timestamptz,
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 6. Staff Activity Log
CREATE TABLE IF NOT EXISTS public.staff_activity_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  staff_id uuid REFERENCES public.staff_members(id) ON DELETE SET NULL,
  action text NOT NULL,
  details text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 7. Staff helper functions (server-side permission checks)
CREATE OR REPLACE FUNCTION private.is_staff()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.staff_members sm
    WHERE sm.user_id = (SELECT auth.uid()) AND sm.is_active = true
  )
$function$;

CREATE OR REPLACE FUNCTION private.has_staff_permission(p_permission text)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.staff_members sm
    JOIN public.staff_roles sr ON sr.id = sm.role_id
    WHERE sm.user_id = (SELECT auth.uid())
      AND sm.is_active = true
      AND sr.is_active = true
      AND coalesce(sr.permissions ->> p_permission, 'false') = 'true'
  )
$function$;

GRANT EXECUTE ON FUNCTION private.is_staff() TO authenticated;
GRANT EXECUTE ON FUNCTION private.has_staff_permission(text) TO authenticated;

-- 8. RLS policies
ALTER TABLE public.system_toggles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS system_toggles_read_all ON public.system_toggles;
CREATE POLICY system_toggles_read_all ON public.system_toggles
  FOR SELECT TO anon, authenticated USING (true);

DROP POLICY IF EXISTS system_toggles_admin_manage ON public.system_toggles;
CREATE POLICY system_toggles_admin_manage ON public.system_toggles
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

ALTER TABLE public.staff_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_roles_read_admin_staff ON public.staff_roles;
CREATE POLICY staff_roles_read_admin_staff ON public.staff_roles
  FOR SELECT TO authenticated
  USING ((SELECT private.is_admin()) OR (SELECT private.is_staff()));

DROP POLICY IF EXISTS staff_roles_admin_manage ON public.staff_roles;
CREATE POLICY staff_roles_admin_manage ON public.staff_roles
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

ALTER TABLE public.staff_members ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_members_admin_all ON public.staff_members;
CREATE POLICY staff_members_admin_all ON public.staff_members
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS staff_members_self_read ON public.staff_members;
CREATE POLICY staff_members_self_read ON public.staff_members
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

ALTER TABLE public.staff_payments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_payments_admin_all ON public.staff_payments;
CREATE POLICY staff_payments_admin_all ON public.staff_payments
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS staff_payments_self_read ON public.staff_payments;
CREATE POLICY staff_payments_self_read ON public.staff_payments
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.staff_members sm
    WHERE sm.id = staff_payments.staff_id
      AND sm.user_id = (SELECT auth.uid())
  ));

ALTER TABLE public.staff_activity_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_log_admin_read ON public.staff_activity_log;
CREATE POLICY staff_log_admin_read ON public.staff_activity_log
  FOR SELECT TO authenticated
  USING ((SELECT private.is_admin()));

DROP POLICY IF EXISTS staff_log_self_insert ON public.staff_activity_log;
CREATE POLICY staff_log_self_insert ON public.staff_activity_log
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.staff_members sm
    WHERE sm.id = staff_activity_log.staff_id
      AND sm.user_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS staff_log_self_read ON public.staff_activity_log;
CREATE POLICY staff_log_self_read ON public.staff_activity_log
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.staff_members sm
    WHERE sm.id = staff_activity_log.staff_id
      AND sm.user_id = (SELECT auth.uid())
  ));

-- 9. Grants
GRANT SELECT ON public.system_toggles TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.system_toggles TO authenticated;
GRANT SELECT ON public.staff_roles TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.staff_roles TO authenticated;
GRANT SELECT ON public.staff_members TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.staff_members TO authenticated;
GRANT SELECT ON public.staff_payments TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.staff_payments TO authenticated;
GRANT SELECT, INSERT ON public.staff_activity_log TO authenticated;
