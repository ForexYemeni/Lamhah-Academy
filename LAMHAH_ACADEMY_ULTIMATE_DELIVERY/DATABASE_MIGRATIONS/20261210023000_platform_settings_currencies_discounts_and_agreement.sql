-- =====================================================================
-- Platform Settings, Multi-Currency Exchange Rates, Course Discounts &
-- Instructor-Academy Commission Agreement Migration
-- =====================================================================

-- 1. Platform Settings (Commission Agreement, Currencies & Exchange Rates)
CREATE TABLE IF NOT EXISTS public.platform_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  default_academy_commission_rate numeric(5,2) NOT NULL DEFAULT 20 CHECK (default_academy_commission_rate >= 0 AND default_academy_commission_rate <= 100),
  agreement_title text NOT NULL DEFAULT 'اتفاقية الشراكة ونسبة الأرباح بين المدرب وإدارة أكاديمية لمحة',
  agreement_terms text NOT NULL DEFAULT $TERMS$1. يقر المدرب بأن جميع المحتويات والدروس المرفوعة أصلية أو يملك كامل الحقوق القانونية لنشرها وتدريسها عبر أكاديمية لمحة.
2. تتولى إدارة أكاديمية لمحة الاستضافة السحابية، الحماية التقنية، التسويق، تحصيل المدفوعات بعملات متعددة، وإصدار الشهادات المعتمدة للطلاب.
3. يتم احتساب وتوزيع عوائد مبيعات الدورات المدفوعة آلياً فور اعتماد إيصال الطالب وفق النسبة المعتمدة (حصة المدرب الصافية مقابل عمولة الأكاديمية التشغيلية).
4. تُودع حصة المدرب في محفظته الخاصة داخل المنصة فور تفعيل اشتراك الطالب، ويحق للمدرب طلب سحب الرصيد المتاح عبر وسائل الدفع المعتمدة في أي وقت.
5. يلتزم المدرب بجودة المادة العلمية ومتابعة تحديثها والإجابة على استفسارات المتدربين والالتزام بسياسات النشر الأكاديمي المعتمدة لدى الإدارة.$TERMS$,
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.platform_settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING;

ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS platform_settings_read_all ON public.platform_settings;
CREATE POLICY platform_settings_read_all ON public.platform_settings
  FOR SELECT TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS platform_settings_admin_manage ON public.platform_settings;
CREATE POLICY platform_settings_admin_manage ON public.platform_settings
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

GRANT SELECT ON public.platform_settings TO anon, authenticated;
GRANT INSERT, UPDATE ON public.platform_settings TO authenticated;

-- 2. Supported Currencies & Live Exchange Rates (USD Base = 1, e.g. YER = 530)
CREATE TABLE IF NOT EXISTS public.supported_currencies (
  code text PRIMARY KEY,
  name_ar text NOT NULL,
  symbol text NOT NULL,
  exchange_rate numeric(14,4) NOT NULL CHECK (exchange_rate > 0),
  is_default boolean NOT NULL DEFAULT false,
  is_active boolean NOT NULL DEFAULT true,
  sort_order integer NOT NULL DEFAULT 0,
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.supported_currencies (code, name_ar, symbol, exchange_rate, is_default, is_active, sort_order)
VALUES
  ('USD', 'دولار أمريكي', '$', 1, true, true, 1),
  ('YER', 'ريال يمني', 'ر.ي', 530, false, true, 2),
  ('SAR', 'ريال سعودي', 'ر.س', 3.75, false, true, 3)
ON CONFLICT (code) DO NOTHING;

ALTER TABLE public.supported_currencies ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS supported_currencies_read_all ON public.supported_currencies;
CREATE POLICY supported_currencies_read_all ON public.supported_currencies
  FOR SELECT TO anon, authenticated
  USING (is_active OR (SELECT private.is_admin()));

DROP POLICY IF EXISTS supported_currencies_admin_manage ON public.supported_currencies;
CREATE POLICY supported_currencies_admin_manage ON public.supported_currencies
  FOR ALL TO authenticated
  USING ((SELECT private.is_admin()))
  WITH CHECK ((SELECT private.is_admin()));

GRANT SELECT ON public.supported_currencies TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.supported_currencies TO authenticated;

-- 3. Instructor Applications: Commission Agreement Acceptance Tracking
ALTER TABLE public.instructor_applications
  ADD COLUMN IF NOT EXISTS agreed_academy_rate numeric(5,2) NOT NULL DEFAULT 20,
  ADD COLUMN IF NOT EXISTS agreement_accepted_at timestamptz;

-- 4. Courses: Promotional Original Price, Discount Label & Guard Updates
ALTER TABLE public.courses
  ADD COLUMN IF NOT EXISTS original_price numeric(14,2) CHECK (original_price IS NULL OR original_price >= 0),
  ADD COLUMN IF NOT EXISTS discount_label text;

DROP POLICY IF EXISTS courses_instructor_update_draft ON public.courses;
CREATE POLICY courses_instructor_update_draft ON public.courses
  FOR UPDATE TO authenticated
  USING (
    instructor_id = (SELECT auth.uid())
    AND (SELECT private.is_active_instructor())
  )
  WITH CHECK (
    instructor_id = (SELECT auth.uid())
    AND (SELECT private.is_active_instructor())
    AND status = ANY (ARRAY['draft'::text, 'rejected'::text, 'pending_review'::text, 'published'::text])
  );

CREATE OR REPLACE FUNCTION private.guard_course_publication()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_default_rate numeric(5,2);
BEGIN
  IF tg_op = 'INSERT' THEN
    SELECT default_academy_commission_rate INTO v_default_rate
    FROM public.platform_settings WHERE id = 1;

    IF auth.uid() IS NOT NULL AND NOT private.is_admin() THEN
      new.academy_commission_rate := coalesce(v_default_rate, 20);
    ELSE
      new.academy_commission_rate := coalesce(new.academy_commission_rate, v_default_rate, 20);
    END IF;
  END IF;

  IF new.slug IS NULL OR btrim(new.slug) = '' THEN
    new.slug := 'course-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
  END IF;

  IF auth.uid() IS NOT NULL AND NOT private.is_admin() THEN
    IF tg_op = 'INSERT' AND new.status IN ('published', 'rejected', 'archived') THEN
      RAISE EXCEPTION 'Only academy administrators can publish, reject, or archive courses';
    END IF;

    IF tg_op = 'UPDATE' THEN
      IF new.status IS DISTINCT FROM old.status THEN
        IF new.status IN ('published', 'rejected', 'archived') THEN
          RAISE EXCEPTION 'Only academy administrators can publish, reject, or archive courses';
        END IF;
        IF old.status = 'published' AND new.status <> 'published' THEN
          RAISE EXCEPTION 'Only academy administrators can change a published course status';
        END IF;
      END IF;

      IF new.academy_commission_rate IS DISTINCT FROM old.academy_commission_rate THEN
        RAISE EXCEPTION 'Only academy administrators can modify the commission rate';
      END IF;
    END IF;
  END IF;

  IF new.original_price IS NOT NULL AND new.original_price <= coalesce(new.price, 0) THEN
    new.original_price := NULL;
  END IF;

  new.is_free := (coalesce(new.price, 0) = 0);
  new.updated_at := now();
  RETURN new;
END;
$function$;

-- 5. Multi-Currency Payment Orders Support
ALTER TABLE public.payment_orders
  ADD COLUMN IF NOT EXISTS paid_currency text NOT NULL DEFAULT 'USD',
  ADD COLUMN IF NOT EXISTS exchange_rate numeric(14,4) NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS paid_amount numeric(14,2);

CREATE OR REPLACE FUNCTION public.get_dashboard_stats()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_role text;
  v_res jsonb;
  v_comm numeric;
  v_yer numeric;
BEGIN
  IF v_uid IS NULL THEN
    RETURN '{}'::jsonb;
  END IF;

  SELECT role INTO v_role FROM public.profiles WHERE id = v_uid;
  SELECT default_academy_commission_rate INTO v_comm FROM public.platform_settings WHERE id = 1;
  SELECT exchange_rate INTO v_yer FROM public.supported_currencies WHERE code = 'YER';

  IF v_role = 'admin' THEN
    SELECT jsonb_build_object(
      'role', 'admin',
      'total_users', (SELECT count(*) FROM public.profiles),
      'total_instructors', (SELECT count(*) FROM public.profiles WHERE role = 'instructor'),
      'published_courses', (SELECT count(*) FROM public.courses WHERE status = 'published'),
      'pending_courses', (SELECT count(*) FROM public.courses WHERE status = 'pending_review'),
      'pending_applications', (SELECT count(*) FROM public.instructor_applications WHERE status = 'pending'),
      'pending_payments', (SELECT count(*) FROM public.payment_orders WHERE status IN ('pending', 'under_review')),
      'pending_payouts', (SELECT count(*) FROM public.payout_requests WHERE status = 'pending'),
      'total_revenue', coalesce((SELECT sum(amount) FROM public.payment_orders WHERE status = 'paid'), 0),
      'commission_rate', coalesce(v_comm, 20),
      'yer_rate', coalesce(v_yer, 530)
    ) INTO v_res;
  ELSIF v_role = 'instructor' THEN
    SELECT jsonb_build_object(
      'role', 'instructor',
      'my_courses', (SELECT count(*) FROM public.courses WHERE instructor_id = v_uid),
      'published_courses', (SELECT count(*) FROM public.courses WHERE instructor_id = v_uid AND status = 'published'),
      'total_students', (
        SELECT count(*)
        FROM public.enrollments e
        JOIN public.courses c ON c.id = e.course_id
        WHERE c.instructor_id = v_uid AND e.status IN ('active', 'completed')
      ),
      'available_balance', coalesce((SELECT available_balance FROM public.instructor_wallets WHERE instructor_id = v_uid), 0),
      'pending_balance', coalesce((SELECT pending_balance FROM public.instructor_wallets WHERE instructor_id = v_uid), 0),
      'total_earned', coalesce((SELECT total_earned FROM public.instructor_wallets WHERE instructor_id = v_uid), 0),
      'commission_rate', coalesce(v_comm, 20),
      'yer_rate', coalesce(v_yer, 530)
    ) INTO v_res;
  ELSE
    SELECT jsonb_build_object(
      'role', 'student',
      'enrolled_courses', (SELECT count(*) FROM public.enrollments WHERE student_id = v_uid AND status IN ('active', 'completed')),
      'completed_lessons', (SELECT count(*) FROM public.lesson_progress WHERE student_id = v_uid AND completed = true),
      'certificates_count', (SELECT count(*) FROM public.certificates WHERE student_id = v_uid),
      'passed_quizzes', (SELECT count(DISTINCT quiz_id) FROM public.quiz_attempts WHERE student_id = v_uid AND passed = true),
      'yer_rate', coalesce(v_yer, 530)
    ) INTO v_res;
  END IF;

  RETURN v_res;
END;
$function$;
